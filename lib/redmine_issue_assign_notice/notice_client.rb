require 'net/http'
require 'uri'

module RedmineIssueAssignNotice
  class NoticeClient
    def notice(message, url)

      Rails.logger.debug "[RedmineIssueAssignNotice] NoticeClient#notice url:#{url}"

      blocklist = DestinationBlocklist.load

      Thread.new do
        begin
          res = post(url, message.to_json, blocklist)

          if res.is_a?(Net::HTTPSuccess)
            Rails.logger.debug "[RedmineIssueAssignNotice] NoticeClient#notice success"
          else
            Rails.logger.warn("[RedmineIssueAssignNotice] Failed request to #{url}")
            Rails.logger.warn("#{res.code} #{res.message} #{response_text(res)}")
          end

        rescue DestinationBlocklist::BlockedError => e
          Rails.logger.warn("[RedmineIssueAssignNotice] Blocked notice: #{e.message}")
        rescue Exception => e
          Rails.logger.warn("[RedmineIssueAssignNotice] Failed request to #{url}")
          Rails.logger.warn(e.inspect)
        end
      end
    end

    private

    def post(url, body, blocklist)
      uri = URI.parse(url)
      unless uri.is_a?(URI::HTTP) && uri.hostname.present?
        raise ArgumentError, 'Not a valid http/https URL'
      end

      http = connect(uri, blocklist)
      begin
        request = Net::HTTP::Post.new(uri.request_uri, 'Content-Type' => 'application/json; charset=UTF-8')
        request.body = body
        http.request(request)
      ensure
        http.finish
      end
    end

    def connect(uri, blocklist)
      return new_http(uri).start if blocklist.nil?

      error = nil
      blocklist.resolve(uri).each do |address|
        begin
          http = new_http(uri)
          # Connect to the IP address that was checked. If the hostname were resolved
          # again here, DNS could return a different (blocked) address.
          http.ipaddr = address
          return http.start
        rescue StandardError => e
          error = e
        end
      end
      raise error
    end

    def new_http(uri)
      http = Net::HTTP.new(uri.hostname, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http
    end

    def response_text(res)
      res.body.to_s.dup.force_encoding(Encoding::UTF_8).scrub.truncate(500)
    end
  end
end
