module Webhooks
  class GithubController < ActionController::API
    before_action :read_request_body
    before_action :verify_signature!

    def create
      return head :ok unless pull_request_review_event?

      repo_full_name = payload.dig("repository", "full_name")
      pr_number = payload.dig("pull_request", "number")
      commit_sha = payload.dig("pull_request", "head", "sha")

      CodeReview.create!(
        repo_full_name: repo_full_name,
        pr_number: pr_number,
        commit_sha: commit_sha,
        status: "pending"
      )

      CodeReviewWorker.perform_async(repo_full_name, pr_number, commit_sha)

      head :ok
    end

    private

    def read_request_body
      @raw_body = request.body.read
      request.body.rewind
    end

    def verify_signature!
      secret = ENV["GITHUB_WEBHOOK_SECRET"]
      signature = request.headers["X-Hub-Signature-256"]

      unless secret.present? && signature.present?
        head :unauthorized
        return false
      end

      digest = OpenSSL::HMAC.hexdigest("SHA256", secret, @raw_body)
      expected = "sha256=#{digest}"

      unless ActiveSupport::SecurityUtils.secure_compare(expected, signature)
        head :unauthorized
        return false
      end
    end

    def payload
      @payload ||= JSON.parse(@raw_body)
    end

    def pull_request_review_event?
      request.headers["X-GitHub-Event"] == "pull_request" &&
        payload["action"].in?(%w[opened synchronize])
    end
  end
end
