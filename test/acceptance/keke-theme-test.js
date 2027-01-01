import { click, visit } from "@ember/test-helpers";
import { test } from "qunit";
import cookie, { removeCookie } from "discourse/lib/cookie";
import { clearCustomLastUnreadUrlCallbacks } from "discourse/models/topic";
import pretender, { response } from "discourse/tests/helpers/create-pretender";
import {
  acceptance,
  publishToMessageBus,
} from "discourse/tests/helpers/qunit-helpers";

const USERS = ["anna", "bo", "cia", "dan"].map((username, index) => ({
  id: index + 1,
  username,
  name: "",
  avatar_template: `/letter_avatar_proxy/v4/letter/${username[0]}/ac8455/{size}.png`,
}));

function buildTopic(id, attrs) {
  return {
    id,
    title: `Topic ${id}`,
    fancy_title: `Topic ${id}`,
    slug: `topic-${id}`,
    posts_count: 5,
    reply_count: 4,
    highest_post_number: 5,
    last_read_post_number: 5,
    created_at: "2026-01-01T10:00:00.000Z",
    bumped_at: "2026-01-05T10:00:00.000Z",
    last_posted_at: "2026-01-05T10:00:00.000Z",
    archetype: "regular",
    visible: true,
    category_id: 1,
    unseen: false,
    posters: [
      { user_id: 1, extras: null, description: "Original Poster" },
      { user_id: 2, extras: null, description: "Frequent Poster" },
      { user_id: 3, extras: "latest", description: "Most Recent Poster" },
    ],
    ...attrs,
  };
}

// What the latest posters plugin tells about each person
function wrote(user, postNumber, daysAgo) {
  return {
    ...user,
    post_number: postNumber,
    posted_at: new Date(Date.now() - daysAgo * 24 * 60 * 60 * 1000),
  };
}

const TOPICS = [
  buildTopic(101),
  buildTopic(102, {
    posts_count: 1,
    reply_count: 0,
    highest_post_number: 1,
    last_read_post_number: 1,
    posters: [
      { user_id: 4, extras: "latest single", description: "Original Poster" },
    ],
  }),
  buildTopic(103, { unread_posts: 2, last_read_post_number: 3 }),
  buildTopic(104, {
    unread_posts: 3,
    last_read_post_number: 2,
    latest_posters: [
      wrote(USERS[2], 5, 0.2),
      wrote(USERS[0], 3, 0.3),
      wrote(USERS[1], 2, 0.4),
    ],
  }),
  buildTopic(105, { unseen: true, last_read_post_number: null }),
  buildTopic(106, {
    last_read_post_number: null,
    latest_posters: [
      wrote(USERS[2], 5, 0.2),
      wrote(USERS[3], 4, 0.5),
      wrote(USERS[0], 3, 400),
    ],
  }),
  buildTopic(107, {
    unread_posts: 3,
    last_read_post_number: 2,
    latest_posters: [wrote(USERS[2], 5, 400), wrote(USERS[3], 4, 401)],
  }),
];

function mockServer(server, helper) {
  mockTopics(server, helper, TOPICS);

  server.get("/categories.json", () =>
    helper.response({
      category_list: {
        can_create_category: false,
        can_create_topic: true,
        categories: [
          {
            id: 1,
            name: "bug",
            slug: "bug",
            color: "e9dd00",
            text_color: "000000",
            topic_count: 12,
            description_excerpt: "About bugs",
            topics: [
              buildTopic(101, { posters: undefined, last_poster: USERS[2] }),
              buildTopic(102, { posters: undefined, last_poster: USERS[3] }),
            ],
          },
          {
            id: 2,
            name: "feature",
            slug: "feature",
            color: "0e76bd",
            text_color: "ffffff",
            topic_count: 0,
            topics: [],
          },
        ],
      },
    })
  );
}

function mockTopics(server, helper, topics) {
  server.get("/latest.json", () =>
    helper.response({
      users: USERS,
      primary_groups: [],
      topic_list: { can_create_topic: true, per_page: 30, topics },
    })
  );
}

const row = (id) => `.topic-list-item[data-topic-id="${id}"]`;

function avatars(id) {
  return [...document.querySelectorAll(`${row(id)} .avatar`)].map(
    (avatar) => avatar.src.match(/letter\/(\w)\//)[1]
  );
}

acceptance("Keke theme | Guests", function (needs) {
  needs.pretender((server, helper) => {
    mockServer(server, helper);
    // Discourse doesn't tell guests what they have read
    mockTopics(
      server,
      helper,
      TOPICS.slice(0, 2).map((topic) => ({
        ...topic,
        last_read_post_number: null,
      }))
    );
  });
  needs.hooks.afterEach(clearCustomLastUnreadUrlCallbacks);
  needs.settings({
    top_menu: "latest|categories",
    desktop_category_page_style: "categories_with_featured_topics",
  });

  test("topic rows", async function (assert) {
    await visit("/latest");

    assert.dom(`${row(101)} .keke-latest-posts__name`).hasText("cia");
    assert.deepEqual(avatars(101), ["c"], "the latest poster");
    assert.dom(`${row(101)} .keke-replies`).includesText("4");
    assert
      .dom(`${row(101)} a.title`)
      .hasAttribute("href", "/t/topic-101/101/5", "links to the latest post");

    assert.deepEqual(avatars(102), ["d"], "the author of a new topic");
    assert.dom(".keke-latest-posts__count").doesNotExist();
    assert.dom(".topic-list-data.views").doesNotExist();
  });

  test("categories", async function (assert) {
    await visit("/categories");

    assert.dom(".keke-category").exists({ count: 2 });
    assert
      .dom(".keke-category:first-child .keke-category__title")
      .exists({ count: 1 }, "only the latest topic");
    assert
      .dom(".keke-category:first-child .keke-latest-posts__name")
      .hasText("cia");
    assert.dom(".keke-category:last-child .keke-latest-posts").doesNotExist();
  });
});

acceptance("Keke theme | Members", function (needs) {
  needs.user();
  needs.pretender(mockServer);

  test("topic rows", async function (assert) {
    await visit("/latest");

    assert.dom(`${row(101)} .keke-latest-posts__name`).hasText("cia");
    assert.deepEqual(avatars(101), ["c"], "one picture when it is read");
    assert.dom(`${row(101)} .keke-latest-posts__count`).doesNotExist();
    assert
      .dom(`${row(101)} a:not(.badge-category__wrapper)`)
      .exists({ count: 1 }, "the title is the only link");

    assert.dom(`${row(103)} .keke-latest-posts__count`).includesText("2");
    assert.deepEqual(avatars(103), ["c"], "only the latest poster is known");
    assert
      .dom(`${row(103)} a.title`)
      .hasAttribute("href", "/t/topic-103/103/4", "links to the first unread");

    assert.deepEqual(avatars(104), ["a", "c"], "unread posters, oldest first");
    assert.dom(`${row(105)} .keke-latest-posts__count`).includesText("5");
    assert.deepEqual(avatars(106), ["d", "c"], "wrote lately");
    assert.deepEqual(avatars(107), ["c"], "nobody wrote lately");
  });

  test("a new reply when the list is open", async function (assert) {
    await visit("/latest");
    assert.deepEqual(avatars(104), ["a", "c"]);

    const topic = TOPICS.find(({ id }) => id === 104);
    const updated = {
      ...topic,
      posts_count: 6,
      highest_post_number: 6,
      unread_posts: 4,
      posters: [{ user_id: 4, extras: "latest", description: "" }],
      latest_posters: [wrote(USERS[3], 6, 0), ...topic.latest_posters],
    };
    mockTopics(pretender, { response }, [updated]);

    await publishToMessageBus("/latest", {
      message_type: "latest",
      topic_id: 104,
      payload: { category_id: 1, archetype: "regular" },
    });
    await click(".show-more .alert");

    assert.dom(`${row(104)} .keke-latest-posts__name`).hasText("dan");
    assert.dom(`${row(104)} .keke-latest-posts__count`).includesText("4");
    assert.deepEqual(avatars(104), ["a", "c", "d"], "the pictures too");
  });
});

acceptance("Keke theme | Phones", function (needs) {
  needs.mobileView();
  needs.pretender(mockServer);
  needs.hooks.afterEach(clearCustomLastUnreadUrlCallbacks);

  test("phones use the same rows", async function (assert) {
    await visit("/latest");

    assert.dom(`${row(101)} .keke-latest-posts`).exists({ count: 1 });
    assert.dom(`${row(101)} .topic-item-stats`).doesNotExist();
  });
});

acceptance("Keke theme | Choosing the colours", function (needs) {
  const COOKIES = ["color_scheme_id", "dark_scheme_id"];
  const palette = (id, name) => ({
    id,
    name,
    is_dark: name.endsWith(", tumma"),
    colors: [{ name: "quaternary", hex: "637882" }],
  });

  needs.pretender(mockServer);
  needs.settings({ navigation_menu: "sidebar" });
  needs.site({
    default_light_color_scheme: palette(1, "Oletus"),
    default_dark_color_scheme: palette(2, "Oletus, tumma"),
    user_color_schemes: [
      palette(3, "Melbourne"),
      palette(4, "Melbourne, tumma"),
      palette(5, "No dark version"),
    ],
  });
  needs.hooks.afterEach(clearCustomLastUnreadUrlCallbacks);
  needs.hooks.beforeEach(() => COOKIES.forEach((name) => removeCookie(name)));
  needs.hooks.afterEach(() =>
    COOKIES.forEach((name) => removeCookie(name, { path: "/" }))
  );

  test("the button in the menu", async function (assert) {
    await visit("/latest");
    await click(".btn-sidebar-toggle");
    await click(".keke-palettes-trigger");

    const option = ".keke-palettes-content .dropdown-menu__item";
    assert.dom(option).exists({ count: 2 });
    assert.dom(`${option} [aria-pressed="true"]`).hasText("Oletus");

    await click(`${option}:last-child button`);
    assert.deepEqual(
      COOKIES.map((name) => cookie(name)),
      ["3", "4"],
      "the light and the dark palette are remembered"
    );
  });
});
