# frozen_string_literal: true

require 'spec_helper'

describe 'firewalld_service settings' do
  platform 'ubuntu', '24.04'
  step_into :firewalld_service
  let(:settings) do
    { 'short' => 'managed', 'description' => 'managed', 'ports' => [%w(443 tcp), %w(80 tcp)],
      'modules' => ['ftp'], 'destination' => { 'ipv4' => '192.0.2.10' }, 'includes' => %w(ssh https) }
  end
  let(:names) { ['managed'] }
  let(:bus) { double('firewalld', getServiceNames: names, getServiceByName: '/managed', getSettings2: settings) }

  before do
    stub_const('DBus', double('DBus', system_bus: bus))
    allow(DBus).to receive(:variant) { |type, value| [type, value] }
    allow(bus).to receive(:[]).and_return(bus)
    allow(bus).to receive(:addService2)
    allow(bus).to receive(:update2)
    allow(bus).to receive(:reload)
  end

  def configure(**properties)
    chef_runner_instance.converge_block do
      firewalld_service 'managed' do
        properties.each { |key, value| public_send(key, value) }
      end
    end
  end

  it 'combines related changes without writing omitted fields' do
    configure(ports: '443/tcp', source_ports: '123/udp', module_names: 'example')
    expect(bus).to have_received(:update2).once.with('ports' => ['a(ss)', [%w(443 tcp)]],
                                                     'source_ports' => ['a(ss)', [%w(123 udp)]],
                                                     'modules' => ['as', ['example']])
    expect(bus).to have_received(:reload).once
  end

  it 'clears lists and destinations using explicit types' do
    configure(includes: [], destination: {})
    expect(bus).to have_received(:update2).with('includes' => ['as', []], 'destination' => ['a{ss}', {}])
  end

  it 'skips reordered or repeated entries and equivalent destination keys' do
    configure(ports: %w(80/tcp 443/tcp 443/tcp), includes: %w(https ssh), destination: { ipv4: '192.0.2.10' })
    expect(bus).not_to have_received(:reload)
  end

  it 'does not repeatedly clear collections omitted by firewalld' do
    configure(protocols: [], helpers: [])
    expect(bus).not_to have_received(:reload)
  end

  context 'with no existing definition' do
    let(:names) { [] }

    it 'submits a complete service on creation' do
      configure(ports: '123/udp', protocols: 'udp')
      expect(bus).to have_received(:addService2).with('managed', hash_including('ports' => ['a(ss)', [%w(123 udp)]],
                                                                                'protocols' => ['as', ['udp']]))
      expect(bus).not_to have_received(:update2)
      expect(bus).to have_received(:reload).once
    end

    it 'blocks invalid port pairs before creation' do
      expect { configure(ports: '53') }.to raise_error(ArgumentError, %r{port/protocol})
      expect(bus).not_to have_received(:addService2)
    end

    it 'rejects self references before creation' do
      expect { configure(includes: 'managed') }.to raise_error(ArgumentError, /itself/)
      expect(bus).not_to have_received(:addService2)
    end

    it 'rejects unknown destination families' do
      expect { configure(destination: { bogus: '192.0.2.1' }) }.to raise_error(ArgumentError, /ipv4 or ipv6/)
      expect(bus).not_to have_received(:addService2)
    end
  end
end
