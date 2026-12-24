# frozen_string_literal: true

require "test/unit"
require_relative "../../lib/redmine_wasm/versions"

class RedmineWasmVersionsTest < Test::Unit::TestCase
  sub_test_case(".latest_redmine_version") do
    test("returns the newest release by version") do
      assert_equal("10.0.0", RedmineWasm::Versions.latest_redmine_version(%w[6.1.7 9.0.1 10.0.0 7.0.4]))
    end

    test("ignores tags that are not releases") do
      assert_equal("7.0.4", RedmineWasm::Versions.latest_redmine_version(%w[7.0.4 8.0.0-rc1 1.0 v9.0.0]))
    end

    test("raises an error without releases") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.latest_redmine_version(%w[1.0 v9.0.0])
      end
    end
  end

  sub_test_case(".wasm_directory_path") do
    setup do
      @paths = %w[6.1.7 6.0.9 latest].map { |name| Pathname("wasm") / name }
    end

    test("returns the directory of the smallest version not older than the one built") do
      assert_equal(Pathname("wasm/6.0.9"), RedmineWasm::Versions.wasm_directory_path("5.1.10", @paths))
      assert_equal(Pathname("wasm/6.1.7"), RedmineWasm::Versions.wasm_directory_path("6.1.0", @paths))
    end

    test("returns the directory of the same version") do
      assert_equal(Pathname("wasm/6.1.7"), RedmineWasm::Versions.wasm_directory_path("6.1.7", @paths))
    end

    test("returns the latest directory for versions newer than the others") do
      assert_equal(Pathname("wasm/latest"), RedmineWasm::Versions.wasm_directory_path("6.1.10", @paths))
    end

    test("raises an error without a directory to use") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.wasm_directory_path("7.0.0", [Pathname("wasm/6.1.7")])
      end
    end
  end

  sub_test_case(".dist_directory_name") do
    test("returns the major and minor versions") do
      assert_equal("7.0", RedmineWasm::Versions.dist_directory_name("7.0.4"))
      assert_equal("10.12", RedmineWasm::Versions.dist_directory_name("10.12.3"))
    end

    test("raises an error for a version that is not a release") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.dist_directory_name("../7.0")
      end
    end
  end

  sub_test_case(".ruby_requirement") do
    test("returns the requirement declared with ruby") do
      gemfile = <<~GEMFILE
        source 'https://rubygems.org'

        ruby '>= 3.2.0', '< 4.1.0'
        gem 'rails', '8.1.4.1'
      GEMFILE
      assert_equal(Gem::Requirement.new(">= 3.2.0", "< 4.1.0"), RedmineWasm::Versions.ruby_requirement(gemfile))
    end

    test("returns the default requirement without ruby") do
      assert_equal(Gem::Requirement.default, RedmineWasm::Versions.ruby_requirement("gem 'rails'\n"))
    end
  end

  sub_test_case(".ruby_wasm_version") do
    setup do
      @requirement = Gem::Requirement.new(">= 3.2.0", "< 4.1.0")
      @sources = {"4.1" => "4.1.0", "4.0" => "4.0.0", "3.4" => "3.4.1", "3.2" => "3.2.4"}
    end

    test("returns the newest version that satisfies the requirement") do
      assert_equal("4.0", RedmineWasm::Versions.ruby_wasm_version(@requirement, @sources))
    end

    test("returns the requested version") do
      assert_equal("3.4", RedmineWasm::Versions.ruby_wasm_version(@requirement, @sources, requested_version: "3.4"))
    end

    test("raises an error for a version that ruby.wasm cannot build") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.ruby_wasm_version(@requirement, @sources, requested_version: "3.3")
      end
    end

    test("raises an error for a version that does not satisfy the requirement") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.ruby_wasm_version(@requirement, @sources, requested_version: "4.1")
      end
    end

    test("raises an error when no version satisfies the requirement") do
      assert_raise(RedmineWasm::Versions::Error) do
        RedmineWasm::Versions.ruby_wasm_version(Gem::Requirement.new(">= 5.0"), @sources)
      end
    end
  end
end
