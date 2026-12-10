# syntax=docker/dockerfile:1
# check=error=true

# This Dockerfile is designed for development, not production.
# Use with docker-compose for local development.

# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
FROM ruby:3.4.13-slim

# Rails app lives here
WORKDIR /rails

# Install base packages
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libyaml-dev pkg-config sqlite3 && \
    rm -rf /var/lib/apt/lists

# Install application gems
COPY Gemfile Gemfile.lock ./
RUN bundle install

# Copy application code
COPY . .

# Start server via Thruster by default, this can be overwritten at runtime
EXPOSE 3000
ENTRYPOINT ["/rails/bin/docker-entrypoint-dev"]
CMD ["./bin/dev"]
