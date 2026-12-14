require "test_helper"

class Perron::Site::Builder::PageTest < ActiveSupport::TestCase
  test "recognize_path_with_pagination_fallback extracts page number from paginated path" do
    page = Perron::Site::Builder::Page.new("/anything/page/2/")

    route_info = page.send(:recognize_path_with_pagination_fallback, "/anything/page/2/")

    assert_equal 2, route_info[:page]
  end

  test "recognize_path_with_pagination_fallback handles high page numbers" do
    page = Perron::Site::Builder::Page.new("/anything/page/15/")

    route_info = page.send(:recognize_path_with_pagination_fallback, "/anything/page/15/")

    assert_equal 15, route_info[:page]
  end

  test "recognize_path_with_pagination_fallback adds page to route params" do
    page = Perron::Site::Builder::Page.new("/articles/page/99/")

    route_info = page.send(:recognize_path_with_pagination_fallback, "/articles/page/99/")

    assert_equal 99, route_info[:page]
  end

  test "recognize_path_with_pagination_fallback handles a paginated root path" do
    page = Perron::Site::Builder::Page.new("/page/2/")

    route_info = page.send(:recognize_path_with_pagination_fallback, "/page/2/")

    assert_equal "content/pages", route_info[:controller]
    assert_equal 2, route_info[:page]
  end

  test "recognize_path_with_pagination_fallback uses the collection's path template" do
    Content::Post.configure { it.pagination.path_template = "/p/:page/" }
    page = Perron::Site::Builder::Page.new("/blog/p/2/")

    route_info = page.send(:recognize_path_with_pagination_fallback, "/blog/p/2/")

    assert_equal "content/posts", route_info[:controller]
    assert_equal "index", route_info[:action]
    assert_equal 2, route_info[:page]
  ensure
    Content::Post.configure { it.pagination.path_template = "/page/:page/" }
  end

  test "recognize_path_with_pagination_fallback prefers more specific templates over shorter ones" do
    Content::Article.configure { it.pagination.path_template = "/:page/" }
    Content::Post.configure { it.pagination.path_template = "/page/:page/" }
    page = Perron::Site::Builder::Page.new("/blog/page/2/")

    route_info = Perron::Site.stub(:collections, [Content::Article, Content::Post]) do
      page.send(:recognize_path_with_pagination_fallback, "/blog/page/2/")
    end

    assert_equal "content/posts", route_info[:controller]
    assert_equal "index", route_info[:action]
    assert_equal 2, route_info[:page]
  ensure
    Content::Article.configure { it.pagination.path_template = "/page/:page/" }
    Content::Post.configure { it.pagination.path_template = "/page/:page/" }
  end
end
