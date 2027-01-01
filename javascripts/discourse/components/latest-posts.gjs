import Component from "@glimmer/component";
import { get } from "@ember/object";
import dAvatar from "discourse/ui-kit/helpers/d-avatar";
import dFormatDate from "discourse/ui-kit/helpers/d-format-date";
import { i18n } from "discourse-i18n";

const DAY = 24 * 60 * 60 * 1000;

// The second line of a topic tells who replied and when:
//
//   ↳ (A)(B)(C) jonkka · 2 tuntia sitten
//
// The arrow starts from the title. If nobody has replied, there is a dot
// instead.
//
// The latest poster always has a picture. The others are people who have written
// lately and whose posts the member hasn't read, so a topic that has been read
// has only one picture. The number of unread posts is in front of the pictures,
// on the same green.
//
// The line isn't a link, because it would go to the same place as the title.
export default class LatestPosts extends Component {
  get topic() {
    return this.args.topic;
  }

  get latestPoster() {
    return this.topic.lastPosterUser ?? get(this.topic, "last_poster");
  }

  get hasReplies() {
    return this.topic.posts_count > 1;
  }

  get unreadCount() {
    return this.args.unseen ? this.topic.posts_count : this.args.unreadPosts;
  }

  get people() {
    const read = this.topic.last_read_post_number ?? 0;
    const lately = Date.now() - settings.active_days * DAY;

    // From the latest posters plugin, at most five people, the newest first.
    // With get() the pictures also change when a new post arrives.
    const people = (get(this.topic, "latest_posters") ?? []).filter(
      (user) => user.post_number > read && new Date(user.posted_at) > lately
    );

    return people.length ? people.toReversed() : [this.latestPoster];
  }

  <template>
    {{#if this.latestPoster}}
      <div class="keke-latest-posts">
        <svg
          aria-hidden="true"
          class="keke-latest-posts__symbol"
          viewBox="0 0 10 14"
        >
          {{#if this.hasReplies}}
            <path d="M.5 1V5.5A2 2 0 0 0 2.5 7.5H9M6.5 5L9 7.5L6.5 10" />
          {{else}}
            <circle cx="7.7" cy="7" r="1.8" />
          {{/if}}
        </svg>

        <span
          class="keke-latest-posts__people {{if this.unreadCount '--unread'}}"
        >
          {{#if this.unreadCount}}
            <span class="keke-latest-posts__count">
              {{this.unreadCount}}
              <span class="sr-only">{{i18n
                  (themePrefix "unread_posts")
                  count=this.unreadCount
                }}</span>
            </span>
          {{/if}}
          <span class="keke-latest-posts__avatars">
            {{~#each this.people as |user|~}}
              {{dAvatar user imageSize="small"}}
            {{~/each~}}
          </span>
        </span>

        <span
          class="keke-latest-posts__name"
        >{{this.latestPoster.username}}</span>
        <span class="sr-only">{{i18n
            (themePrefix (if this.hasReplies "replied" "started"))
          }}</span>
        <span aria-hidden="true">·</span>
        {{dFormatDate this.topic.bumpedAt format="medium-with-ago"}}
      </div>
    {{/if}}
  </template>
}
