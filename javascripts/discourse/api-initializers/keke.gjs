import { apiInitializer } from "discourse/lib/api";
import { number } from "discourse/lib/formatter";
import { i18n } from "discourse-i18n";
import CategoryList from "../components/category-list";
import LatestPosts from "../components/latest-posts";
import PaletteSelector from "../components/palette-selector";

const RepliesCell = <template>
  <td class="keke-replies topic-list-data">
    {{i18n
      (themePrefix "replies")
      count=@topic.replyCount
      number=(number @topic.replyCount)
    }}
  </td>
</template>;

export default apiInitializer((api) => {
  // Topic lists: the title, who replied and when, and the number of replies.
  // Phones use the same rows as larger screens.
  api.registerValueTransformer("topic-list-columns", ({ value: columns }) => {
    columns.delete("posters");
    columns.delete("views");
    columns.delete("activity");
    columns.replace("replies", { item: RepliesCell });
    return columns;
  });

  api.registerValueTransformer("topic-list-item-mobile-layout", () => false);

  api.renderInOutlet(
    "topic-list-main-link-bottom",
    <template>
      {{! The line in front of the row tells this to those who see it }}
      <div class="sr-only">{{@outletArgs.topic.category.name}}</div>
      <LatestPosts
        @topic={{@outletArgs.topic}}
        @unreadPosts={{@outletArgs.topic.unread_posts}}
        @unseen={{@outletArgs.topic.unseen}}
      />
    </template>
  );

  // The column titles are hidden, so the button for selecting many topics at
  // once goes next to the tabs
  api.registerValueTransformer("bulk-select-in-nav-controls", () => true);

  // Guests go straight to the latest post. Members continue where they left off.
  if (!api.getCurrentUser()) {
    api.registerCustomLastUnreadUrlCallback((topic) => topic.lastPostUrl);
  }

  // The Alueet page
  api.renderInOutlet(
    "categories-only-wrapper",
    <template>
      {{#if @outletArgs.categories}}
        <CategoryList @categories={{@outletArgs.categories}} />
      {{/if}}
    </template>
  );

  // The button for choosing the colours, next to the one for dark mode
  api.renderInOutlet("sidebar-footer-actions", PaletteSelector);

  // Hide the sidebar on first page load
  api.container.lookup("controller:application")?.set("showSidebar", false);
});
