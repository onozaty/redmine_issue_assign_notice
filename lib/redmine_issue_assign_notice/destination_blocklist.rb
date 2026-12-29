require 'ipaddr'
require 'socket'

module RedmineIssueAssignNotice
  # Blocked notice destinations listed in config/configuration.yml.
  # The format of the entries is the same as webhook_blocklist of Redmine.
  class DestinationBlocklist
    CONFIG_KEY = 'redmine_issue_assign_notice_blocklist'

    class BlockedError < StandardError; end

    # Returns nil if the setting is absent or empty.
    def self.load
      entries = Array(Redmine::Configuration[CONFIG_KEY]).map(&:to_s).reject(&:blank?)
      entries.empty? ? nil : new(entries)
    end

    def initialize(entries)
      @networks = []
      @hosts = []
      @domains = []

      entries.each do |entry|
        begin
          @networks << IPAddr.new(entry)
        rescue IPAddr::Error
          if entry.start_with?('*.')
            @domains << normalize_host(entry[2..-1])
          else
            @hosts << normalize_host(entry)
          end
        end
      end
    end

    # Returns the IP addresses to connect to.
    # Raises BlockedError if the notice must not be sent.
    def resolve(uri)
      # Do not include the whole URL, because webhook URLs contain secrets.
      destination = "#{uri.scheme}://#{uri.host}:#{uri.port}"

      if blocked_host?(uri.hostname)
        raise BlockedError, "#{destination} is in the blocklist"
      end

      addresses = lookup(uri.hostname)
      if addresses.empty?
        raise BlockedError, "#{destination} could not be resolved"
      end
      if addresses.any? { |address| blocked_address?(address) }
        raise BlockedError, "#{destination} resolves to an address in the blocklist"
      end

      addresses
    end

    private

    def normalize_host(host)
      host.downcase.chomp('.')
    end

    def lookup(host)
      Addrinfo.getaddrinfo(host, nil, nil, :STREAM).map(&:ip_address).uniq
    rescue SocketError
      []
    end

    # Like webhook_blocklist, "*.example.com" also matches "example.com".
    def blocked_host?(host)
      host = normalize_host(host)
      @hosts.include?(host) ||
        @domains.any? { |domain| host == domain || host.end_with?(".#{domain}") }
    end

    def blocked_address?(address)
      # Convert IPv4-mapped IPv6 addresses (::ffff:127.0.0.1) to IPv4.
      ip = IPAddr.new(address.sub(/%.*\z/, '')).native
      @networks.any? { |network| network.family == ip.family && network.include?(ip) }
    end
  end
end
