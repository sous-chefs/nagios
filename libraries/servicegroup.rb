# frozen_string_literal: true

#
# Author:: Sander Botman <sbotman@schubergphilis.com>
# Cookbook:: nagios
# Library:: servicegroup
#
# Copyright:: 2014, Sander Botman
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require_relative 'base'

class Nagios
  #
  #  This class holds all methods with regard to servicegroup options,
  #  that are used within nagios configurations.
  #
  class Servicegroup < Nagios::Base
    attr_reader   :servicegroup_name,
                  :member_pairs,
                  :members,
                  :servicegroup_members

    attr_accessor :alias,
                  :notes,
                  :notes_url,
                  :action_url

    def initialize(servicegroup_name)
      @servicegroup_name = servicegroup_name
      @member_pairs = []
      @members = {}
      @servicegroup_members = {}
      super()
    end

    def definition
      get_definition(configured_options, 'servicegroup')
    end

    def import(hash)
      update_options(hash)
      update_members(hash, 'members', Nagios::Service, true)
      update_members(hash, 'servicegroup_members', Nagios::Servicegroup)
    end

    def members_list
      @member_pairs.sort.flatten.join(',')
    end

    def member_pairs=(pairs)
      unless pairs.is_a?(Array) && pairs.all? { |pair| valid_pair?(pair) }
        raise ArgumentError, 'member_pairs must contain [host, service] string pairs'
      end

      @member_pairs |= pairs.map { |host, service| [hostname(host.strip), service.strip] }
    end

    def push(obj)
      case obj
      when Nagios::Service
        push_object(obj, @members)
      when Nagios::Servicegroup
        push_object(obj, @servicegroup_members)
      end
    end

    def pop(obj)
      return if obj == self
      case obj
      when Nagios::Service
        if @members.key?(obj.to_s)
          pop_object(obj, @members)
          obj.pop(self)
        end
      when Nagios::Servicegroup
        if @servicegroup_members.key?(obj.to_s)
          pop_object(obj, @servicegroup_members)
        end
      end
    end

    def self.create(name)
      Nagios.instance.find(Nagios::Servicegroup.new(name))
    end

    def servicegroup_members_list
      @servicegroup_members.values.map(&:to_s).sort.join(',')
    end

    def to_s
      servicegroup_name
    end

    private

    def config_options
      {
        'servicegroup_name' => 'servicegroup_name',
        'members_list' => 'members',
        'servicegroup_members_list' => 'servicegroup_members',
        'alias' => 'alias',
        'notes' => 'notes',
        'notes_url' => 'notes_url',
        'action_url' => 'action_url',
      }
    end

    def valid_pair?(pair)
      pair.is_a?(Array) && pair.size == 2 &&
        pair.all? { |entry| entry.is_a?(String) && !entry.strip.empty? && !entry.match?(/[,\r\n]/) }
    end

    def merge_members(obj)
      self.member_pairs = obj.member_pairs
      obj.members.each_value { |m| push(m) }
      obj.servicegroup_members.each_value { |m| push(m) }
    end
  end
end
