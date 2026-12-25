# frozen_string_literal: true

require 'shellwords'
require 'ipaddr'

module FirewallCookbook
  module Helpers
    module FirewalldDBus
      def firewalld(system_bus)
        system_bus['org.fedoraproject.FirewallD1']
      end

      def firewalld_object(system_bus)
        firewalld(system_bus)['/org/fedoraproject/FirewallD1']
      end

      def firewalld_interface(system_bus)
        firewalld_object(system_bus)['org.fedoraproject.FirewallD1']
      end

      def config_object(system_bus)
        firewalld(system_bus)['/org/fedoraproject/FirewallD1/config']
      end

      def config_interface(system_bus)
        config_object(system_bus)['org.fedoraproject.FirewallD1.config']
      end

      def icmptype_interface(dbus, icmptype_path)
        icmptype_object = firewalld(dbus)[icmptype_path]
        icmptype_object['org.fedoraproject.FirewallD1.config.icmptype']
      end

      def ipset_interface(dbus, ipset_path)
        ipset_object = firewalld(dbus)[ipset_path]
        ipset_object['org.fedoraproject.FirewallD1.config.ipset']
      end

      def helper_interface(dbus, helper_path)
        helper_object = firewalld(dbus)[helper_path]
        helper_object['org.fedoraproject.FirewallD1.config.helper']
      end

      def service_interface(dbus, service_path)
        service_object = firewalld(dbus)[service_path]
        service_object['org.fedoraproject.FirewallD1.config.service']
      end

      def policy_interface(dbus, policy_path)
        policy_object = firewalld(dbus)[policy_path]
        policy_object['org.fedoraproject.FirewallD1.config.policy']
      end

      def zone_interface(dbus, zone_path)
        zone_object = firewalld(dbus)[zone_path]
        zone_object['org.fedoraproject.FirewallD1.config.zone']
      end

      def delete_dbus_object(type, interface_type)
        dbus = DBus.system_bus
        config = config_interface(dbus)
        return unless config.public_send("get#{type}Names").include?(new_resource.short)

        path = config.public_send("get#{type}ByName", new_resource.short)
        object = firewalld(dbus)[path]["org.fedoraproject.FirewallD1.config.#{interface_type}"]
        converge_by("Delete #{type} #{new_resource.short}") do
          object.remove
          firewalld_interface(dbus).reload
        end
      end

      def normalise_dbus_value(key, value)
        case key.to_s
        when 'ports', 'source_ports'
          value.map { |port| port.join('/') }
        when 'forward_ports'
          value.map { |tuple| format_forward_port(*tuple) }
        else
          value
        end
      end

      def same_rich_rules?(current, desired)
        desired && current.map { |rule| Shellwords.split(rule) }.sort == desired.map { |rule| Shellwords.split(rule) }.sort
      end

      def format_forward_port(port, protocol, target_port, address)
        result = "port=#{port}:proto=#{protocol}"
        result << ":toport=#{target_port}" unless target_port.empty?
        result << ":toaddr=#{address}" unless address.empty?
        result
      end

      def normalise_forward_ports(value)
        entries = value.is_a?(Array) ? value : [value]
        entries.map { |entry| format_forward_port(*parse_forward_ports(entry)) }.uniq
      end

      def parse_forward_ports(entry)
        if entry.is_a?(Hash)
          fields = entry.transform_keys(&:to_s)
          unknown = fields.keys - %w(port protocol to_port to_address)
          raise ArgumentError, "Unknown forward port fields: #{unknown.join(', ')}" unless unknown.empty?

          port, protocol, target_port, address = fields.values_at('port', 'protocol', 'to_port', 'to_address').map(&:to_s)
        else
          match = entry.to_s.match(/\Aport=([^:]+):proto=([^:]+)(?::toport=([^:]*))?(?::toaddr=(.+))?\z/)
          raise ArgumentError, "Invalid forward port: #{entry}" unless match

          port, protocol, target_port, address = match.captures.map(&:to_s)
        end

        raise ArgumentError, 'Unsupported forward port protocol' unless %w(tcp udp sctp dccp).include?(protocol)
        raise ArgumentError, 'Specify a destination port or address' if target_port.empty? && address.empty?

        validate_forward_port(port)
        validate_forward_port(target_port) unless target_port.empty?
        ::IPAddr.new(address) unless address.empty?
        [port, protocol, target_port, address]
      rescue ::IPAddr::InvalidAddressError
        raise ArgumentError, 'Invalid forward port destination address'
      end

      def validate_forward_port(value)
        match = value.match(/\A(\d{1,5})(?:-(\d{1,5}))?\z/)
        if match
          first = match[1].to_i
          last = (match[2] || match[1]).to_i
          return if first.between?(1, 65_535) && last.between?(first, 65_535)
        end

        raise ArgumentError, "Invalid forward port or range: #{value}"
      end

      def forward_ports_to_dbus(new_resource)
        fwp = new_resource.forward_ports.map do |e|
          parse_forward_ports(e)
        end
        DBus.variant('a(ssss)', fwp)
      end
    end
  end
end
