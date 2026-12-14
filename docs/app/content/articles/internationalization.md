---
section: content
position: 7
title: Internationalization
description: Serve translated content with locale-prefixed URLs, per-locale feeds and hreflang alternates.
---

Perron can build a multilingual site. It reads Rails' own i18n configuration and treats content files in locale subdirectories as translations of the files in the collection's base directory.

> [!important]
> Internationalization is considered beta. While used in [production](https://spinalcms.com), new insights might change existing API before a new major release.


## Enable translations

List the locales in your Rails configuration:

```ruby
# config/application.rb
config.i18n.available_locales = [:en, :nl]
config.i18n.default_locale = :en
```

Perron is localized as soon as more than one locale is available. Sites with a single locale behave exactly as before.


## Content layout

The base directory holds the default locale. Every other locale gets a subdirectory named after it, with the same filename stem:

```
app/content/posts/
  2024-01-12-hello-world.md      # en (default)
  nl/2024-01-12-hello-world.md   # nl
```

Filenames pair translations. The `slug` can differ per language, so translated URLs stay natural:

```yaml
# app/content/posts/nl/2024-01-12-hello-world.md
---
title: Hallo wereld
slug: hallo-wereld
---
```

A locale file replaces its default counterpart. Untranslated files still render under every locale, so a partially translated site never has gaps:

- `/blog/hello-world/` renders the English post
- `/nl/blog/hallo-wereld/` renders the Dutch post
- `/nl/pricing/` renders `pages/pricing.erb` (no Dutch file)

Data sources follow the same convention with a locale suffix: `app/content/data/users.nl.yml` is used for `:nl`, and `users.yml` is the fallback.


## Routes

Wrap the content routes in a locale scope. The constraint restricts the segment to configured locales, so `/fr/...` does not match:

```ruby
# config/routes.rb
Rails.application.routes.draw do
  root to: "content/pages#root"

  scope "(:locale)", locale: Perron::Locales.constraint do
    resources :posts, path: "blog", module: :content, only: %w[index show]
    resources :pages, path: "/", module: :content, only: %w[show]
  end
end
```

Include `Perron::Localized` in your base controller to set `I18n.locale` per request and to keep generated URLs inside the current locale:

```ruby
class ApplicationController < ActionController::Base
  include Perron::Localized
end
```

With a `root` route defined, Perron also registers a `/:locale` route to the same controller and action, so `/nl` serves the translated root without another route.


## Prefix the default locale

By default the default locale lives at `/` and other locales at `/nl/`. To prefix every locale, set:

```ruby
Perron.configure do |config|
  config.i18n.prefix_default_locale = true
end
```

The default locale then builds to `/en/`, and `/` is no longer generated.


## Generated output

Once locales are configured, Perron localizes everything that references URLs:

- Pages are built into per-locale directories (`/nl/...`), with `prefix_default_locale` respected.
- Feeds are generated per locale, with `self` and `id` links pointing at the localized feed.
- The sitemap lists every locale and annotates each URL with `hreflang` alternates and an `x-default`.
- Meta tags render `rel="alternate"` links with `hreflang` and use the default-locale URL as the canonical for untranslated pages.
