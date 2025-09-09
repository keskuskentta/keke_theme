import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import { htmlSafe } from "@ember/template";
import formatDate from "discourse/helpers/format-date";
import avatar from "discourse/helpers/avatar";

// Templates for desktop activity-column
const KekeActivityHeader = <template>
  <th class="activity">{{i18n (themePrefix "latest_post")}}</th>
</template>;

const KekeActivityCell = <template>
  <td class="activity {{if @topic.isNew 'recent'}} topic-list-data">
    {{avatar @topic.lastPosterUser imageSize="medium"}}
    <span class="latest-info">
      <span class="name">{{@topic.last_poster_username}}</span>
      <span>{{formatDate @topic.bumpedAt format="medium-with-ago"}}</span>
    </span>
  </td>
</template>;

export default apiInitializer("1.39.0", (api) => {

  // Change desktop topic-list columns
  api.registerValueTransformer("topic-list-columns", ({ value: columns }) => {
    columns.add("keke-activity", {
      header: KekeActivityHeader,
      item: KekeActivityCell,
      after: "posts"
    });
    columns.delete("activity");
    columns.delete("posters");
    return columns;
  });

  // Add isNew property to topic model for bolding most recently updated topics
  api.modifyClass("model:topic", {
    pluginId: 'keke',
    get isNew() {
      const bumpedAt = this.bumpedAt;
      if (!bumpedAt) return false;
      
      // Check if the topic was bumped within the last 4 hours
      const fourHoursAgo = Date.now() - (4 * 60 * 60 * 1000);
      const bumpedAtTime = bumpedAt instanceof Date ? bumpedAt.getTime() : new Date(bumpedAt).getTime();
      
      return bumpedAtTime > fourHoursAgo;
    }
  });

  // Modify topic-link to point to the last post for anonymous users
  const loggedInUser = api.getCurrentUser();
  api.renderInOutlet(
    "topic-link",
    <template>
      {{#if loggedInUser}}
          {{yield}}
      {{else}}
          {{~! no whitespace ~}}
            <a
              href={{@outletArgs.topic.lastPostUrl}}
              data-topic-id={{@outletArgs.topic.id}}
              class="title"
              ...attributes
              >{{htmlSafe @outletArgs.topic.fancyTitle}}</a>
          {{~! no whitespace ~}}
      {{/if}}
    </template>
  );

  // Remove the default avatar in mobile with empty template
  api.renderInOutlet(
    "topic-list-item-mobile-avatar",
    <template></template>
  );

  // Add latest poster avatar + username + timestamp to mobile
  api.renderInOutlet(
    "topic-list-item-mobile-bumped-at",
    <template>
      <div class="keke-mobile-latest-poster {{if @outletArgs.topic.isNew 'recent'}}">
        <a href={{@outletArgs.topic.lastPostUrl}}>
          {{avatar @outletArgs.topic.lastPosterUser imageSize="small"}}
          <span class="latest-info">
            <span>{{formatDate @outletArgs.topic.bumpedAt format="tiny" noTitle="true"}}</span>
          </span>
        </a>
      </div>
    </template>
  );

  // Hide the sidebar on first page load
  const applicationController = api.container.lookup("controller:application");
  applicationController.set("showSidebar", false);
});
