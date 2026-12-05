module EmailReputationAPI
  # A bot report you sent. status is "pending", "confirmed" or "rejected".
  class Report
    attr_reader :id, :domain, :status, :note, :created_at, :reviewed_at

    def self.from_h(data)
      new(
        id: data.fetch("id"),
        domain: data.fetch("domain"),
        status: data.fetch("status"),
        note: data["note"],
        created_at: data["created_at"],
        reviewed_at: data["reviewed_at"]
      )
    end

    def initialize(id:, domain:, status:, note:, created_at:, reviewed_at:)
      @id = id
      @domain = domain
      @status = status
      @note = note
      @created_at = created_at
      @reviewed_at = reviewed_at
      freeze
    end

    def pending? = status == "pending"
    def confirmed? = status == "confirmed"
    def rejected? = status == "rejected"
  end
end
