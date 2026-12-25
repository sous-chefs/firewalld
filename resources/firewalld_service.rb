# frozen_string_literal: true

unified_mode true
include FirewallCookbook::Helpers::FirewalldDBus

provides :firewalld_service,
         os: 'linux'

property :version,
         String,
         description: 'see version attribute of service tag in firewalld.service(5).'
property :short,
         String,
         name_property: true,
         description: 'see short tag in firewalld.service(5).'
property :description,
         String,
         default: lazy { name },
         description: 'see description tag in firewalld.service(5).'
property :ports,
         [Array, String],
         description: 'array of port and protocol pairs. See port tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }
property :module_names,
         [Array, String],
         description: 'array of kernel netfilter helpers, see module tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }
property :destination,
         Hash,
         description: 'hash of {IP family : IP address} where \'IP family\' key can be either \'ipv4\' or \'ipv6\'. See destination tag in firewalld.service(5).',
         coerce: proc { |destinations| destinations.transform_keys(&:to_s) }
property :protocols,
         [Array, String],
         description: 'array of protocols, see protocol tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }
property :source_ports,
         [Array, String],
         description: 'array of port and protocol pairs. See source-port tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }
property :includes,
         [Array, String],
         description: 'array of service includes, see include tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }
property :helpers,
         [Array, String],
         description: 'array of service helpers, see helper tag in firewalld.service(5).',
         coerce: proc { |o| Array(o).uniq.sort }

load_current_value do |new_resource|
  sysbus = DBus.system_bus
  firewalld_service = sysbus['org.fedoraproject.FirewallD1']
  firewalld_object = firewalld_service['/org/fedoraproject/FirewallD1/config']
  fw_config = firewalld_object['org.fedoraproject.FirewallD1.config']
  if fw_config.getServiceNames.include?(new_resource.short)
    service_path = fw_config.getServiceByName(new_resource.short)
    object = firewalld_service[service_path]
    config_service = object['org.fedoraproject.FirewallD1.config.service']
    config_service.getSettings2.each do |k, v|
      k = 'module_names' if k == 'modules'
      next unless new_resource.class.properties.key?(k.to_sym)
      send(k, normalise_dbus_value(k, v))
    end
  else
    Chef::Log.info "Service #{new_resource.short} does not exist. Will be created."
    current_value_does_not_exist!
  end
end

action :update do
  dbus = DBus.system_bus
  config = config_interface(dbus)
  name = new_resource.short
  exists = config.getServiceNames.include?(name)
  settings = service_settings(exists)
  unless exists && settings.empty?
    converge_by("Configure firewalld service #{name}") do
      if exists
        service_interface(dbus, config.getServiceByName(name)).update2(settings)
      else
        config.addService2(name, settings)
      end
      firewalld_interface(dbus).reload
    end
  end
end

action :delete do
  delete_dbus_object('Service', 'service')
end

action_class do
  include FirewallCookbook::Helpers
  include FirewallCookbook::Helpers::FirewalldDBus

  def service_settings(exists)
    if Array(new_resource.includes).include?(new_resource.short)
      raise ArgumentError, 'A service cannot include itself'
    end

    new_resource.class.state_properties.each_with_object({}) do |property, settings|
      key = property.name
      value = new_resource.public_send(key)
      next if value.nil?
      if exists
        current = current_resource.public_send(key)
        next if current == value
        next if current.nil? && (value == [] || value == {})
      end

      field = key == :module_names ? 'modules' : key.to_s
      settings[field] = service_value(key, value)
    end
  end

  def service_value(key, value)
    case key
    when :ports, :source_ports
      pairs = value.map do |entry|
        unless entry.is_a?(String) && entry.match?(%r{\A[^/\s]+/(tcp|udp|sctp|dccp)\z})
          raise ArgumentError, "Expected port/protocol in #{key}"
        end
        entry.split('/')
      end
      DBus.variant('a(ss)', pairs)
    when :destination
      raise ArgumentError, 'Expected ipv4 or ipv6 destinations' unless (value.keys - %w(ipv4 ipv6)).empty?

      DBus.variant('a{ss}', value)
    when :module_names, :protocols, :includes, :helpers
      DBus.variant('as', value)
    else
      value
    end
  end
end
