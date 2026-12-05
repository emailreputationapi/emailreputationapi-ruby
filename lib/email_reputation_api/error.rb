module EmailReputationAPI
  # The API returned an error, or couldn't be reached (code "unavailable").
  # #code is the API's stable error code, e.g. "quota_exceeded".
  class Error < StandardError
    attr_reader :code, :status

    def initialize(message, code:, status: nil)
      super(message)
      @code = code
      @status = status
    end

    def self.unavailable(cause)
      new("Couldn't reach EmailReputationAPI: #{cause.message}", code: "unavailable")
    end

    # The API couldn't be reached, or had a server error.
    def unavailable?
      code == "unavailable" || (!status.nil? && status >= 500)
    end

    def quota_exceeded?
      %w[quota_exceeded report_quota_exceeded].include?(code)
    end
  end
end
