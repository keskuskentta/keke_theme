# frozen_string_literal: true

# Parts of the core features examples can be skipped like so:
#   it_behaves_like "having working core features", skip_examples: %i[login likes]
#
# List of keywords for skipping examples:
# login, likes, profile, topics, topics:read, topics:reply, topics:create,
# search, search:quick_search, search:full_page
#
# For more details, see https://meta.discourse.org/t/-/361381
RSpec.describe "Core features", type: :system do
  before { upload_theme_or_component }

  # These checks open a category from the menu, which the theme keeps closed at
  # first. Opening a topic is still checked when replying to one.
  it_behaves_like "having working core features", skip_examples: %i[topics:read]
end
