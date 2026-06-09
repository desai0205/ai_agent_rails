class CodeReviewWorker
  include Sidekiq::Worker

  def perform(repo_full_name, pr_number, commit_sha)
    code_review = CodeReview.find_by!(
      repo_full_name: repo_full_name,
      pr_number: pr_number,
      commit_sha: commit_sha
    )

    code_review.update!(status: "processing")

    client = Octokit::Client.new(access_token: ENV.fetch("GITHUB_ACCESS_TOKEN"))
    files = client.pull_request_files(repo_full_name, pr_number)
    diff = build_diff(files)

    analysis_markdown = AiAnalyzerService.new(diff).call

    client.add_comment(repo_full_name, pr_number, analysis_markdown)

    code_review.update!(
      status: "completed",
      analysis_result: { markdown: analysis_markdown }
    )
  rescue StandardError => e
    code_review&.update!(
      status: "failed",
      analysis_result: { error: e.message }
    )
  end

  private

  def build_diff(files)
    files.filter_map do |file|
      next if file.patch.blank?

      <<~DIFF
        --- #{file.filename}
        #{file.patch}
      DIFF
    end.join("\n")
  end
end
