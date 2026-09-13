# frozen_string_literal: true

require "perron/relation"
require "perron/resource/configuration"
require "perron/resource/core"
require "perron/resource/class_methods"
require "perron/resource/associations"
require "perron/resource/metadata"
require "perron/resource/previewable"
require "perron/resource/publishable"
require "perron/resource/reading_time"
require "perron/resource/related"
require "perron/resource/renderer"
require "perron/resource/scopes"
require "perron/resource/slug"
require "perron/resource/searchable"
require "perron/resource/separator"
require "perron/resource/sourceable"
require "perron/resource/sweeper"
require "perron/resource/adjacency"
require "perron/resource/table_of_content"
require "perron/resource/updatable"

module Perron
  class Resource
    include ActiveModel::Validations

    include Configuration
    include Core
    include ClassMethods
    include Associations
    include ReadingTime
    include Searchable
    include Sourceable
    include Publishable
    include Previewable
    include Scopes
    include Sweeper
    include Adjacency
    include TableOfContent

    attr_reader :file_path, :id

    def initialize(file_path)
      @errors = ActiveModel::Errors.new(self)
      @file_path = file_path
      @id = generate_id

      raise Errors::FileNotFoundError, "No such file: #{file_path}" unless File.exist?(file_path)
    end

    def pluck(*attributes)
      raise ArgumentError, "wrong number of arguments (given 0, expected 1+)" if attributes.empty?

      if attributes.size == 1
        public_send(attributes.first)
      else
        attributes.map { |attr| public_send(attr) }
      end
    end

    def filename = File.basename(@file_path)

    def slug = Perron::Resource::Slug.new(self, frontmatter).create

    def locale
      segments = @file_path.to_s.split(File::SEPARATOR)
      locale_names = Perron::Locales.available_locales.map(&:to_s)
      index = segments.rindex { locale_names.include?(it) }

      segments[index].to_sym if index
    end
    alias_method :path, :slug
    alias_method :to_param, :slug

    def translation_key
      @translation_key ||= begin
        locale_names = Perron::Locales.available_locales.map(&:to_s)
        segments = File.expand_path(@file_path.to_s).split(File::SEPARATOR)
        input = File.expand_path(Perron.configuration.input.to_s).split(File::SEPARATOR)

        segments = segments.drop(input.length) if segments.first(input.length) == input

        locale_index = segments.index { locale_names.include?(it) }
        segments.delete_at(locale_index) if locale_index

        basename = segments.pop.to_s
        stem = Perron.configuration.allowed_extensions
          .sort_by { it.length }
          .reverse
          .reduce(basename.sub(Perron::Resource::Publishable::DATE_REGEX, "")) { |name, extension| name.delete_suffix(".#{extension}") }

        (segments + [stem]).join("/")
      end
    end

    def metadata
      Perron::Resource::Metadata.new(
        resource: self,
        frontmatter: frontmatter,
        collection: collection
      ).data
    end

    def raw_content = File.read(@file_path)
    alias_method :raw, :raw_content

    def content
      page_content = Perron::Resource::Separator.new(raw_content).content

      return Perron::Resource::Renderer.erb(page_content, resource: self) if erb_processing?

      render_inline_erb using: page_content
    end

    def inline(layout: "application", **options)
      {html: content, layout: layout}.merge(options)
    end

    def collection = Collection.new(self.class.model_name.collection)

    def related_resources(limit: 5) = Perron::Site::Resource::Related.new(self).find(limit:)
    alias_method :related, :related_resources

    def root?
      slug == "/"
    end

    def destroy
      File.delete(@file_path) and self
    end

    private

    ID_LENGTH = 8

    def frontmatter
      @frontmatter ||= Perron::Resource::Separator.new(raw_content).frontmatter
    end

    def generate_id
      Digest::SHA1.hexdigest(
        @file_path.delete_prefix(Perron.configuration.input.to_s).parameterize
      ).first(ID_LENGTH)
    end

    def render_inline_erb(using:)
      using.gsub(/<%=\s*erbify\s+do\s*%>(.*?)<%\s*end\s*%>/m) do
        Perron::Resource::Renderer.erb(Regexp.last_match(1).strip_heredoc, resource: self)
      end
    end

    def erb_processing?
      return false if metadata.erb == false

      @file_path.ends_with?(".erb") || metadata.erb == true
    end
  end
end
