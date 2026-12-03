# Development / review image. The application code is mounted as a volume
# (see compose.yaml), gems are baked into the image.
FROM ruby:3.4.13-slim

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential curl git libsqlite3-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists/*

ENV HOME=/tmp \
    BUNDLE_PATH=/usr/local/bundle

WORKDIR /app

COPY Gemfile Gemfile.lock .ruby-version ./
RUN bundle install && chmod -R a+rwX "$BUNDLE_PATH"

COPY . .

EXPOSE 3000
ENTRYPOINT ["bin/docker-entrypoint"]
CMD ["bin/rails", "server", "-b", "0.0.0.0"]
