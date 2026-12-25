# frozen_string_literal: true

require 'spec_helper'

describe 'firewalld_ipset membership' do
  platform 'ubuntu', '24.04'
  step_into :firewalld_ipset
  let(:existing) { %w(192.0.2.2 192.0.2.1) }
  let(:names) { ['managed'] }
  let(:bus) { double('firewalld', getIPSetNames: names, getIPSetByName: '/managed', getEntries: existing) }

  before do
    stub_const('DBus', double('DBus', system_bus: bus))
    allow(bus).to receive(:[]).and_return(bus)
    allow(bus).to receive(:getSettings).and_return(['', 'managed', 'managed', 'hash:net', { 'maxelem' => '100' }, existing])
    allow(bus).to receive(:setEntries)
    allow(bus).to receive(:reload)
  end

  def apply(mode, members, **properties)
    chef_runner_instance.converge_block do
      firewalld_ipset 'managed' do
        entries members
        properties.each { |key, value| public_send(key, value) }
        action mode
      end
    end
  end

  it 'adds only missing entries and reloads once' do
    apply(:add_entries, %w(192.0.2.1 192.0.2.3))
    expect(bus).to have_received(:setEntries).with(existing + ['192.0.2.3']).once
    expect(bus).to have_received(:reload).once
  end

  it 'removes only requested entries' do
    apply(:remove_entries, '192.0.2.1')
    expect(bus).to have_received(:setEntries).with(['192.0.2.2'])
    expect(bus).to have_received(:reload).once
  end

  it 'skips repeated additions and removals' do
    apply(:add_entries, existing)
    apply(:remove_entries, '192.0.2.3')
    expect(bus).not_to have_received(:reload)
  end

  it 'preserves an omitted type and compares entries as a set and options as strings' do
    apply(:update, existing.reverse + existing, options: { maxelem: 100 })
    expect(bus).not_to have_received(:reload)
  end

  it 'allows explicit replacement and clearing' do
    expect(bus).to receive(:setType).with('hash:ip')
    apply(:update, [], type: 'hash:ip')
    expect(bus).to have_received(:setEntries).with([])
    expect(bus).to have_received(:reload).once
  end

  context 'with no set' do
    let(:names) { [] }

    it 'skips removal from a missing set' do
      apply(:remove_entries, existing)
      expect(bus).not_to have_received(:reload)
    end

    it 'requires creation before adding members' do
      expect { apply(:add_entries, existing) }.to raise_error(ArgumentError, /Create ipset/)
    end
  end
end
