require File.expand_path('../../test_helper', __FILE__)

class DestinationBlocklistTest < ActiveSupport::TestCase
  Blocklist = RedmineIssueAssignNotice::DestinationBlocklist

  def assert_blocked(entries, url)
    assert_raises(Blocklist::BlockedError, "#{url} should be blocked") { Blocklist.new(entries).resolve(URI.parse(url)) }
  end

  def stub_lookup(*addresses)
    Addrinfo.stubs(:getaddrinfo).returns(addresses.map { |address| Addrinfo.tcp(address, 0) })
  end

  def test_load_returns_nil_when_not_configured
    [nil, [], ['']].each do |value|
      Redmine::Configuration.with(Blocklist::CONFIG_KEY => value) do
        assert_nil Blocklist.load
      end
    end
  end

  def test_load_does_not_use_webhook_blocklist
    Redmine::Configuration.with('webhook_blocklist' => ['127.0.0.0/8']) do
      assert_nil Blocklist.load
    end
  end

  def test_blocks_ip_addresses
    entries = ['127.0.0.0/8', '::1', '0.0.0.0', '169.254.0.0/16', 'fe80::/10']
    %w[
      http://127.0.0.1/ http://127.1/ http://2130706433/ http://0x7f000001/
      http://[::1]:3000/ http://[::ffff:127.0.0.1]/ http://[::ffff:7f00:1]/
      http://0.0.0.0/ http://169.254.169.254/latest http://[fe80::1]/
    ].each { |url| assert_blocked entries, url }
  end

  def test_allows_addresses_not_in_the_list
    addresses = Blocklist.new(['10.0.0.0/8']).resolve(URI.parse('http://127.0.0.1:8065/hooks/x'))

    assert_equal ['127.0.0.1'], addresses
  end

  def test_blocks_hostname_resolved_to_blocked_address
    stub_lookup '192.0.2.1', '10.0.0.1'

    assert_blocked ['10.0.0.0/8'], 'https://chat.example.com/'
  end

  def test_blocks_hostnames
    stub_lookup '192.0.2.1'
    entries = ['Internal.example.com.', '*.example.org.']

    %w[
      http://internal.example.com/ http://INTERNAL.example.com/ http://internal.example.com./
      http://a.example.org/ http://a.b.example.org/ http://example.org/
    ].each { |url| assert_blocked entries, url }

    %w[http://a.internal.example.com/ http://badexample.org/].each do |url|
      assert_equal ['192.0.2.1'], Blocklist.new(entries).resolve(URI.parse(url))
    end
  end

  def test_blocks_unresolvable_hostname
    Addrinfo.stubs(:getaddrinfo).raises(SocketError)

    assert_blocked ['10.0.0.0/8'], 'http://missing.invalid/'
  end

  def test_message_does_not_include_the_whole_url
    error = assert_raises(Blocklist::BlockedError) do
      Blocklist.new(['127.0.0.0/8']).resolve(URI.parse('http://user:pass@127.0.0.1:8065/secret'))
    end

    assert_includes error.message, 'http://127.0.0.1:8065 '
    assert_not_includes error.message, 'secret'
    assert_not_includes error.message, 'pass'
  end
end
