require_relative "lib/y3mail"

Gem::Specification.new do |spec|
  spec.name = "y3mail"
  spec.version = Y3Mail::VERSION
  spec.summary = "Client for the y3yuyuyo.my.id temp mail API"
  spec.license = "MIT"
  spec.files = ["lib/y3mail.rb", "README.md"]
  spec.required_ruby_version = ">= 2.7"
end
