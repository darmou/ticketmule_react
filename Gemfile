source 'https://rubygems.org'
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby '3.4.13'

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem 'rails', '~> 8.1.0'

# Use sqlite3 as the database for Active Record
gem 'sqlite3', '~> 2.1'
gem 'pg', '~> 1.2'
gem "activerecord-session_store"
# Use Puma as the app server
gem 'puma', '>= 5.6'
gem "propshaft"

gem 'devise'
# See https://github.com/rails/execjs#readme for more supported runtimes
# gem 'mini_racer', platforms: :ruby

# Build JSON APIs with ease. Read more: https://github.com/rails/jbuilder
gem 'acts_as_reportable'
gem 'api-pagination'
gem 'pagy', '~> 43.0'
gem 'jbuilder', '~> 2.7'
gem 'rack-cors'
gem 'ruport'
# Required by ruport on Ruby 3.4+, where csv is no longer a default gem
gem 'csv'
gem 'prawn'
gem 'prawn-rails', '~> 1.6'
gem 'jsonapi-serializer'

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Vite.js integration in Ruby web apps [https://vite-ruby.netlify.app/]
gem "vite_rails"

gem 'file_validators', '~> 2.3.0'


gem 'figaro'

# Use Active Storage variant
gem 'image_processing', '~> 1.12'


# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', '>= 1.4.2', require: false

group :development, :test do
  # Call 'byebug' anywhere in the code to stop execution and get a debugger console
  gem 'byebug', platforms: [:mri, :mingw, :x64_mingw]
  gem 'pry'
  gem 'rubocop-faker'
  gem 'pry-byebug'
  gem 'rspec-rails'
end

group :development do
  # Access an interactive console on exception pages or by calling 'console' anywhere in the code.
  gem 'listen', '~> 3.2'
  gem 'web-console', '>= 3.3.0'
  # Spring speeds up development by keeping your application running in the background. Read more: https://github.com/rails/spring
  gem 'spring'
  #gem 'spring-watcher-listen', '~> 2.0.0'
end

group :test do
  # Adds support for Capybara system testing and selenium driver
  gem 'capybara', '>= 2.15', '< 4.0'
  gem 'selenium-webdriver'
  gem 'database_cleaner'
  gem 'factory_bot_rails', '~> 6.5'
  gem 'faker'
  gem 'shoulda-matchers', '~> 8.0'
end

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: [:mingw, :mswin, :x64_mingw, :jruby]

