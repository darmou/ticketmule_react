# syntax=docker/dockerfile:1
FROM ruby:3.4.13

# Node.js 24 LTS (pnpm 11 requires the node:sqlite builtin, absent before node 22+),
# PostgreSQL client + dev headers
# (libpq-dev is needed to compile the pg gem's native extension)
RUN curl -sL https://deb.nodesource.com/setup_24.x | bash - \
  && apt-get update -qq \
  && apt-get install -y --no-install-recommends nodejs postgresql-client libpq-dev \
  && rm -rf /var/lib/apt/lists/*

# pnpm via corepack (version pinned by the packageManager field in package.json)
RUN corepack enable

WORKDIR /usr/src/app

# Dependency layers first so they stay cached while the app code changes
COPY Gemfile Gemfile.lock ./
RUN bundle install

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

COPY . .

# NOTE: no assets:precompile here. This image is used by docker-compose for local
# development, where the bind mount hides anything precompiled and vite dev serves
# the assets. Precompile at deploy time if you ever build a production image.

# Add a script to be executed every time the container starts.
COPY entrypoint.sh /usr/bin/
RUN chmod +x /usr/bin/entrypoint.sh
ENTRYPOINT ["entrypoint.sh"]
EXPOSE 3000

# Configure the main process to run when running the image
CMD ["rails", "server", "-b", "0.0.0.0"]
