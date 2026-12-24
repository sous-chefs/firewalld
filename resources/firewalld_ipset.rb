# frozen_string_literal: true

unified_mode true

provides :firewalld_ipset,
         os: 'linux'

property :version,
         String,
         description: 'see version attribute of ipset tag in firewalld.ipset(5).'
property :short,
         String,
         name_property: true,
         description: 'see short tag in firewalld.ipset(5).'
property :description,
         String,
         default: lazy { name },
         description: 'see description tag in firewalld.ipset(5).'
property :type,
         String,
         default: 'hash:ip',
         description: 'see type attribute of ipset tag in firewalld.ipset(5).',
         equal_to:
           %w(hash:ip hash:ip,mark hash:ip,port hash:ip,port,ip hash:ip,port,net hash:mac hash:net hash:net,iface hash:net,net hash:net,port hash:net,port,net)
property :options,
         Hash,
         description: 'hash of {option : value} . See options tag in firewalld.ipset(5).',
         coerce: proc { |options| options.transform_keys(&:to_s).transform_values(&:to_s) }
property :entries,
         [Array, String],
         description: 'array of entries, see entry tag in firewalld.ipset(5).',
         coerce: proc { |values| Array(values).uniq.sort }

load_current_value do |new_resource|
  sysbus = DBus.system_bus
  firewalld_service = sysbus['org.fedoraproject.FirewallD1']
  firewalld_object = firewalld_service['/org/fedoraproject/FirewallD1/config']
  fw_config = firewalld_object['org.fedoraproject.FirewallD1.config']
  if fw_config.getIPSetNames.include?(new_resource.short)
    ipset_path = fw_config.getIPSetByName(new_resource.short)
    object = firewalld_service[ipset_path]
    config_ipset = object['org.fedoraproject.FirewallD1.config.ipset']
    settings = config_ipset.getSettings
    version settings.first
    # short settings[1]
    description settings[2]
    type settings[3]
    options settings[4]
    entries settings[5]
  else
    Chef::Log.info "Ipset #{new_resource.short} does not exist. Will be created."
    current_value_does_not_exist!
  end
end

action :update do
  dbus = DBus.system_bus
  fw = firewalld_interface(dbus)
  fw_config = config_interface(dbus)
  reload = false
  if !fw_config.getIPSetNames.include?(new_resource.short)
    values = [
      new_resource.version || '',
      new_resource.short,
      default_description(new_resource),
      new_resource.type,
      new_resource.options || {},
      new_resource.entries || [],
    ]
    converge_by "Add ipset #{new_resource.short}" do
      fw_config.addIPSet(new_resource.short, values)
    end
    reload = true
  else
    ipset_path = fw_config.getIPSetByName(new_resource.short)
    ipset = ipset_interface(dbus, ipset_path)
    converge_if_changed :version do
      ipset.setVersion new_resource.version if new_resource.version
      reload = true
    end
    converge_if_changed :description do
      ipset.setDescription default_description(new_resource)
      reload = true
    end
    if new_resource.property_is_set?(:type)
      converge_if_changed :type do
        ipset.setType new_resource.type
        reload = true
      end
    end
    converge_if_changed :options do
      ipset.setOptions(new_resource.options || {})
      reload = true
    end
    converge_if_changed :entries do
      ipset.setEntries new_resource.entries if new_resource.entries
      reload = true
    end
  end

  if reload
    converge_by ['reload permanent configuration of firewalld'] do
      fw.reload
    end
  end
end

action :add_entries do
  change_entries(:add)
end

action :remove_entries do
  change_entries(:remove)
end

action :delete do
  delete_dbus_object('IPSet', 'ipset')
end

action_class do
  include FirewallCookbook::Helpers
  include FirewallCookbook::Helpers::FirewalldDBus

  def change_entries(operation)
    raise ArgumentError, 'Provide entries to manage' if new_resource.entries.nil? || new_resource.entries.empty?

    dbus = DBus.system_bus
    config = config_interface(dbus)
    name = new_resource.short
    unless config.getIPSetNames.include?(name)
      return if operation == :remove
      raise ArgumentError, "Create ipset #{name} before adding entries"
    end

    ipset = ipset_interface(dbus, config.getIPSetByName(name))
    current = ipset.getEntries
    desired = operation == :add ? current | new_resource.entries : current - new_resource.entries
    return if desired == current

    converge_by("#{operation} entries in ipset #{name}") do
      ipset.setEntries(desired)
      firewalld_interface(dbus).reload
    end
  end
end
