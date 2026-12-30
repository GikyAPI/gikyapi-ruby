Gem::Specification.new do |spec|
  spec.name          = "gikyapi"
  spec.version       = "1.0.2"
  spec.authors       = ["Giky API"]
  spec.email         = ["support@gikyapi.com"]
  spec.summary       = "Official zero-dependency Ruby SDK for Giky API (gikyapi.com)"
  spec.description   = "Zero-dependency Ruby client for Giky API (https://gikyapi.com/) — unified async REST API and MCP gateway for 54 live AI image, video, and music models."
  spec.homepage      = "https://gikyapi.com/"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.6.0"
  spec.metadata = {
    "homepage_uri"      => "https://gikyapi.com/",
    "documentation_uri" => "https://gikyapi.com/docs/client-libraries/",
    "source_code_uri"   => "https://github.com/GikyAPI/gikyapi-ruby",
    "bug_tracker_uri"   => "https://github.com/GikyAPI/gikyapi-ruby/issues"
  }
  spec.files         = Dir["lib/**/*.rb", "README.md", "LICENSE"]
  spec.require_paths = ["lib"]
end
