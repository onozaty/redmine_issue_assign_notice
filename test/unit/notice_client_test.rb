require File.expand_path('../../test_helper', __FILE__)

class NoticeClientTest < ActiveSupport::TestCase
  CONFIG_KEY = RedmineIssueAssignNotice::DestinationBlocklist::CONFIG_KEY
  PROXY_VARIABLES = %w[http_proxy HTTP_PROXY https_proxy HTTPS_PROXY no_proxy NO_PROXY]

  def setup
    @env = PROXY_VARIABLES.map { |name| [name, ENV.delete(name)] }.to_h
    @client = RedmineIssueAssignNotice::NoticeClient.new
    @warnings = []
    Rails.logger.stubs(:warn).with { |message| @warnings << message }
    @status = '200 OK'
    @requests = Queue.new
    @server = TCPServer.new('127.0.0.1', 0)
    @port = @server.addr[1]
    @server_thread = Thread.new { loop { handle(@server.accept) } }
  end

  def teardown
    @server_thread.kill
    @server.close
    ENV.update(@env)
  end

  def handle(socket)
    head = +''
    while (line = socket.gets) && line != "\r\n"
      head << line
    end
    @requests << [head, socket.read(head[/content-length: (\d+)/i, 1].to_i)]
    socket.write "HTTP/1.1 #{@status}\r\nContent-Length: 8\r\nConnection: close\r\n\r\nresponse"
    socket.close
  end

  def notice(url, blocklist = nil)
    Redmine::Configuration.with(CONFIG_KEY => blocklist) do
      @client.notice({ :text => 'test' }, url).join
    end
  end

  # Fails instead of waiting forever if the request was not sent.
  def received_request
    assert_not @requests.empty?, "No request was sent. #{@warnings.inspect}"
    @requests.pop
  end

  def assert_sent(url, blocklist)
    notice(url, blocklist)

    head, body = received_request
    assert_match %r{\APOST /hooks/x\?a=1 HTTP}, head
    assert_match %r{^content-type: application/json; charset=UTF-8\r$}i, head
    assert_equal '{"text":"test"}', body
    assert_empty @warnings
  end

  def test_sends_without_blocklist
    assert_sent "http://127.0.0.1:#{@port}/hooks/x?a=1", nil
  end

  def test_sends_when_not_blocked
    assert_sent "http://127.0.0.1:#{@port}/hooks/x?a=1", ['10.0.0.0/8']
  end

  def test_logs_error_response
    @status = '404 Not Found'

    notice("http://127.0.0.1:#{@port}/")

    assert_equal '404 Not Found response', @warnings.last
  end

  def test_logs_invalid_url
    ['ftp://127.0.0.1/', '127.0.0.1/', 'http://a b/'].each do |url|
      @warnings.clear
      notice(url)
      assert_includes @warnings.first, "Failed request to #{url}"
    end
  end

  def test_connects_to_checked_address
    # The hostname cannot be resolved, so this fails unless the checked address is used.
    Addrinfo.stubs(:getaddrinfo).returns([Addrinfo.tcp('127.0.0.1', 0)])

    notice("http://chat.invalid:#{@port}/", ['10.0.0.0/8'])

    assert_match(/^host: chat\.invalid:#{@port}\r$/i, received_request.first)
  end

  def test_sends_via_proxy
    Addrinfo.stubs(:getaddrinfo).returns([Addrinfo.tcp('192.0.2.1', 0)])
    ENV['http_proxy'] = "http://127.0.0.1:#{@port}"

    notice('http://chat.invalid/x', ['10.0.0.0/8'])
    assert_match %r{\APOST http://chat\.invalid/x HTTP}, received_request.first

    # Fails after CONNECT, because the test server does not support TLS.
    notice('https://chat.invalid/x', ['10.0.0.0/8'])
    assert_match(/\ACONNECT 192\.0\.2\.1:443 HTTP/, received_request.first)
  end

  def test_does_not_send_when_blocked
    notice("http://127.0.0.1:#{@port}/secret", ['127.0.0.0/8'])

    assert @requests.empty?
    assert_equal 1, @warnings.size
    assert_includes @warnings.first, "Blocked notice: http://127.0.0.1:#{@port}"
    assert_not_includes @warnings.first, 'secret'
  end
end
