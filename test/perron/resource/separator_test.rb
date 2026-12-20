require "test_helper"

class Perron::Site::Resource::SeparatorTest < ActiveSupport::TestCase
  def test_parses_frontmatter_and_content
    content = <<~CONTENT
      ---
      title: Test Title
      date: 2023-05-15
      ---
      This is the actual content.
    CONTENT
    separator = Perron::Resource::Separator.new(content)

    assert_equal "This is the actual content.", separator.content
    assert_equal "Test Title", separator.frontmatter.title
    assert_equal Date.new(2023, 5, 15), separator.frontmatter.date
  end

  def test_handles_content_without_frontmatter
    content = "Just plain content with no frontmatter"
    separator = Perron::Resource::Separator.new(content)

    assert_equal content, separator.content
    assert_empty separator.frontmatter.to_h
  end

  def test_handles_empty_frontmatter
    content = <<~CONTENT
      ---
      ---
      Content with empty frontmatter
    CONTENT
    separator = Perron::Resource::Separator.new(content)

    assert_equal "Content with empty frontmatter", separator.content
    assert_empty separator.frontmatter.to_h
  end

  def test_parses_inline_array_syntax
    content = <<~CONTENT
      ---
      authors: [alice, bob]
      ---
      Content
    CONTENT
    separator = Perron::Resource::Separator.new(content)
    assert_equal ["alice", "bob"], separator.frontmatter.authors
  end

  def test_parses_yaml_list_syntax
    content = <<~CONTENT
      ---
      authors:
        - alice
        - bob
      ---
      Content
    CONTENT
    separator = Perron::Resource::Separator.new(content)
    assert_equal ["alice", "bob"], separator.frontmatter.authors
  end

  def test_treats_a_leading_thematic_break_as_content_not_frontmatter
    content = <<~CONTENT
      ---

      An intro paragraph.

      ---

      The rest of the post.
    CONTENT
    separator = Perron::Resource::Separator.new(content)

    assert_equal content, separator.content
    assert_empty separator.frontmatter.to_h
  end

  def test_ignores_a_scalar_between_the_fences
    content = "---\nJust a sentence, not a mapping\n---\nBody\n"
    separator = Perron::Resource::Separator.new(content)

    assert_equal content, separator.content
    assert_empty separator.frontmatter.to_h
  end

  def test_ignores_three_dashes_inside_a_frontmatter_value
    content = "---\ntitle: Ruby --- a love story\ndraft: true\n---\nBody\n"
    separator = Perron::Resource::Separator.new(content)

    assert_equal "Ruby --- a love story", separator.frontmatter.title
    assert_equal true, separator.frontmatter.draft
    assert_equal "Body", separator.content
  end

  def test_parses_mixed_types_in_frontmatter
    content = <<~CONTENT
      ---
      title: Hello
      tags: [ruby, yaml]
      categories:
        - tech
        - tutorial
      ---
      Content
    CONTENT
    separator = Perron::Resource::Separator.new(content)

    assert_equal "Hello", separator.frontmatter.title
    assert_equal ["ruby", "yaml"], separator.frontmatter.tags
    assert_equal ["tech", "tutorial"], separator.frontmatter.categories
  end
end
