# frozen_string_literal: true

require "pathname"
require "rubygems"

module RedmineWasm
  # Chooses the versions to build with. These methods take what bin/build has
  # read from the outside, such as the tags of Redmine, and run no commands.
  module Versions
    class Error < StandardError
    end

    RELEASE_TAG_PATTERN = /\A\d+\.\d+\.\d+\z/
    LATEST_NAME = "latest"

    class << self
      # Returns the newest release among the tags of Redmine, such as "7.0.4".
      def latest_redmine_version(tags)
        versions = tags.grep(RELEASE_TAG_PATTERN)
        raise Error, "no release of Redmine is found in the tags" if versions.empty?

        versions.max_by { |version| Gem::Version.new(version) }
      end

      # Returns the directory under wasm/ that has the files for
      # redmine_version: the one of the smallest version not older than it, or
      # the "latest" one when there is none.
      def wasm_directory_path(redmine_version, paths)
        version = Gem::Version.new(redmine_version)
        versioned_paths = paths.select { |path| path.basename.to_s.match?(RELEASE_TAG_PATTERN) }
        path = versioned_paths.
          select { |path| version <= Gem::Version.new(path.basename.to_s) }.
          min_by { |path| Gem::Version.new(path.basename.to_s) }
        return path if path

        latest_path = paths.find { |path| path.basename.to_s == LATEST_NAME }
        raise Error, "no directory for Redmine #{redmine_version} is found" unless latest_path

        latest_path
      end

      # Returns the name of the directory of dist/ to build Redmine of
      # redmine_version into: its major and minor versions, such as "7.0".
      def dist_directory_name(redmine_version)
        raise Error, "not a release of Redmine: #{redmine_version}" unless redmine_version.match?(RELEASE_TAG_PATTERN)

        redmine_version.split(".").first(2).join(".")
      end

      # Returns the requirement of Ruby that a Gemfile declares with "ruby".
      def ruby_requirement(gemfile)
        line = gemfile.each_line.find { |line| line.match?(/\Aruby\s/) }
        return Gem::Requirement.default unless line

        Gem::Requirement.new(*line.scan(/'([^']*)'|"([^"]*)"/).map(&:compact).flatten)
      end

      # Returns the version of Ruby for ruby.wasm, such as "4.0".
      #
      # sources maps the versions that ruby.wasm can build, by major and minor
      # version, to the versions of Ruby they build, such as "4.0" => "4.0.0".
      # Without requested_version, the newest one that satisfies requirement is
      # chosen.
      def ruby_wasm_version(requirement, sources, requested_version: nil)
        if requested_version
          source_version = sources[requested_version]
          raise Error, "ruby.wasm cannot build Ruby #{requested_version}: choose one of #{sources.keys.join(", ")}" unless source_version
          raise Error, "Redmine requires Ruby #{requirement}, but ruby.wasm builds Ruby #{source_version} for #{requested_version}" unless requirement.satisfied_by?(Gem::Version.new(source_version))

          return requested_version
        end

        version, = sources.
          select { |_, source_version| requirement.satisfied_by?(Gem::Version.new(source_version)) }.
          max_by { |_, source_version| Gem::Version.new(source_version) }
        raise Error, "ruby.wasm builds no Ruby that satisfies #{requirement}" unless version

        version
      end
    end
  end
end
