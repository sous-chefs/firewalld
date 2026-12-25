# frozen_string_literal: true

require 'spec_helper'

{ firewalld_zone: ['Zone', :getSettings2, :update2], firewalld_policy: ['Policy', :getSettings, :update] }.each do |resource, (type, read, write)|
  describe "#{resource} port forwarding" do
    platform 'ubuntu', '24.04'
    step_into resource
    let(:bus) { double('firewalld') }
    let(:current) { [['443', 'tcp', '8443', '']] }

    before do
      stub_const('DBus', double('DBus', system_bus: bus))
      allow(DBus).to receive(:variant) { |signature, value| [signature, value] }
      allow(bus).to receive(:[]).and_return(bus)
      allow(bus).to receive("get#{type}Names").and_return(['managed'])
      allow(bus).to receive("get#{type}ByName").and_return('/managed')
      allow(bus).to receive(read).and_return('description' => 'managed', 'forward_ports' => current)
      allow(bus).to receive(write)
      allow(bus).to receive(:reload)
    end

    def apply_ports(resource, entries)
      chef_runner_instance.converge_block do
        public_send(resource, 'managed') do
          forward_ports entries
        end
      end
    end

    it 'accepts a structured range and an IPv6 address' do
      apply_ports(resource, { port: '8080-8081', protocol: 'tcp', to_port: '80-81', to_address: '2001:db8::10' })
      expect(bus).to have_received(write).with('forward_ports' => ['a(ssss)', [['8080-8081', 'tcp', '80-81', '2001:db8::10']]])
      expect(bus).to have_received(:reload).once
    end

    it 'accepts a remote address without changing the destination port' do
      apply_ports(resource, 'port=53:proto=udp:toaddr=192.0.2.10')
      expect(bus).to have_received(write).with('forward_ports' => ['a(ssss)', [['53', 'udp', '', '192.0.2.10']]])
    end

    it 'compares duplicate string and hash forms without a reload' do
      apply_ports(resource, ['port=443:proto=tcp:toport=8443', { 'port' => 443, 'protocol' => 'tcp', 'to_port' => 8443 }])
      expect(bus).not_to have_received(write)
      expect(bus).not_to have_received(:reload)
    end

    it 'rejects malformed forwarding settings before writing' do
      %w(port=90-80:proto=tcp:toport=80 port=80:proto=udp:toport=65536 port=80:proto=tcp
         port=80:proto=bogus:toport=80 port=80:proto=tcp:toaddr=example.invalid).each do |entry|
        expect { apply_ports(resource, entry) }.to raise_error(ArgumentError)
      end
      expect(bus).not_to have_received(write)
      expect(bus).not_to have_received(:reload)
    end
  end
end
