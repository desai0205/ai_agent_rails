class AiAnalyzerService
  GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"
  GROQ_MODEL = "llama-3.3-70b-versatile"

  def initialize(diff_text)
    @diff_text = diff_text
  end

  def call
    response = connection.post(GROQ_URL) do |req|
      req.headers["Content-Type"] = "application/json"
      req.headers["Authorization"] = "Bearer #{ENV.fetch('GROQ_API_KEY')}"
      req.body = request_body.to_json
    end

    parse_response(response)
  end

  private

  def connection
    @connection ||= Faraday.new do |f|
      f.options.timeout = 120
      f.options.open_timeout = 30
      f.adapter Faraday.default_adapter
    end
  end

  def request_body
    {
      model: GROQ_MODEL,
      messages: [
        { role: "user", content: prompt }
      ],
      temperature: 0.3
    }
  end

  def prompt
    <<~PROMPT
      You are an expert Ruby on Rails code review agent. Analyze the pull request diff below and produce a thorough review.

      Your response MUST use clean Markdown syntax only. Do not wrap the entire response in a code fence.
      Structure your review with exactly these four sections as level-2 headings:

      ## PR Reviewer
      Evaluate high-level behavioral and logic impact. Explain what the change does, whether the approach is sound, and flag regressions or edge cases.

      ## Security Checker
      Scan for OWASP Top 10 vulnerabilities, unsafe database habits (SQL injection, mass assignment, missing authorization), hardcoded secrets, and key leaks.

      ## Gas/Resource Optimization
      Pinpoint memory bottlenecks, N+1 queries, unindexed loops, unnecessary allocations, and other performance concerns relevant to Ruby/Rails.

      ## Architecture Feedback
      Suggest alignment with SOLID principles, clean abstractions, separation of concerns, and maintainability improvements.

      Be specific: reference file names and changed lines where possible. If a section has no findings, state that briefly rather than omitting the section.

      ---

      Diff to analyze:

      ```diff
      #{@diff_text}
      ```
    PROMPT
  end

  def parse_response(response)
    unless response.success?
      raise "Groq API error (#{response.status}): #{response.body}"
    end

    body = JSON.parse(response.body)
    text = body.dig("choices", 0, "message", "content")

    raise "Empty response from Groq API" if text.blank?

    text.strip
  rescue JSON::ParserError => e
    raise "Failed to parse Groq API response: #{e.message}"
  end
end
