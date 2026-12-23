# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/nagios'
require_relative '../../libraries/contact'
require_relative '../../libraries/contactgroup'
require_relative '../../libraries/host'
require_relative '../../libraries/hostgroup'
require_relative '../../libraries/service'
require_relative '../../libraries/servicegroup'
require_relative '../../libraries/command'
require_relative '../../libraries/timeperiod'
require_relative '../../libraries/custom_option'

RSpec.describe 'Nagios membership' do
  before { allow(Nagios).to receive(:instance).and_return(Nagios.new) }

  it 'leaves host exclusions to Nagios without emitting a second membership' do
    Nagios::Hostgroup.create('web').import('members' => 'one,two')
    service = Nagios::Service.create('HTTP')
    service.import('hostgroup_name' => 'web', 'host_name' => '!two', 'servicegroups' => 'checks')
    expect(service.definition).to match(/host_name\s+!two/)
    expect(service.definition).to match(/servicegroups\s+checks/)
    expect(Nagios::Servicegroup.create('checks').definition).not_to match(/\bmembers\b/)
  end

  it 'keeps group-side service names on their service' do
    Nagios::Servicegroup.create('checks').import('members' => 'HTTP')
    expect(Nagios::Service.create('HTTP').servicegroups_list).to eq('checks')
  end

  it 'emits distinct explicit host and service pairs' do
    group = Nagios::Servicegroup.create('checks')
    group.import('member_pairs' => [%w(web HTTP), %w(web HTTP), ['db', 'Load average']])
    expect(group.definition).to match(/members\s+db,Load average,web,HTTP/)
    expect { group.import('member_pairs' => [['bad']]) }.to raise_error(ArgumentError)
  end

  %w(hostgroup contactgroup servicegroup).each do |type|
    klass = Nagios.const_get(type.capitalize)
    it "nests #{type} in one direction" do
      parent = klass.create('parent')
      parent.import("#{type}_members" => 'child')
      expect(parent.definition).to match(/#{type}_members\s+child/)
      expect(klass.create('child').definition).not_to include('parent')
    end

    it "merges #{type} members as objects" do
      group = klass.create('ops')
      group.import('members' => 'one,two')
      copy = klass.new('copy')
      copy.merge_members!(group)
      expect(copy.members.keys).to eq(%w(one two))
    end

    it "unlinks #{type} members on both sides" do
      group = klass.create('ops')
      group.import('members' => 'one')
      obj = group.members.fetch('one')
      group.pop(obj)
      expect(group.members).to be_empty
      expect(obj.public_send("#{type}s")).to be_empty
    end
  end

  it 'keeps excluded hostnames normalized and ignores blank entries' do
    Nagios.instance.normalize_hostname = true
    service = Nagios::Service.create('DNS')
    service.import('host_name' => '!WEB, ,DB')
    expect(service.definition).to match(/host_name\s+db,!web/)
  end

  it 'normalizes frozen array entries and symbol keys' do
    service = Nagios::Service.create('DNS')
    service.import(host_name: [' one ', '', ' two '].freeze)
    expect(service.host_name_list).to eq('one,two')
  end

  it 'preserves service recipients, targets and membership on merge' do
    service = Nagios::Service.create('DNS')
    service.import('contacts' => 'ops', 'host_name' => 'one,!two', 'servicegroups' => '+services')
    copy = Nagios::Service.new('DNS')
    copy.merge_members!(service)
    expect(copy.definition).to match(/host_name\s+one,!two/)
    expect(copy.definition).to match(/servicegroups\s+\+services/)
    expect(copy.contacts.keys).to eq(['ops'])
    expect(copy.servicegroups_list).to eq('services')
  end

  it 'detaches the specified time period without clearing another one' do
    service = Nagios::Service.create('DNS')
    hours = Nagios::Timeperiod.new('day')
    service.push(hours)
    service.notification_period = 'night'
    service.pop(hours)
    expect(service.check_period).to be_nil
    expect(service.notification_period).to eq('night')
  end
end
