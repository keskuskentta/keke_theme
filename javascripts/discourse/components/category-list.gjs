import { get } from "@ember/helper";
import { trustHTML } from "@ember/template";
import dCategoryLink from "discourse/ui-kit/helpers/d-category-link";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";
import LatestPosts from "./latest-posts";

// The Alueet page: each category with its latest topic
const CategoryList = <template>
  <ul class="keke-categories">
    {{#each @categories as |category|}}
      <li
        class={{dConcatClass "keke-category" (if category.isMuted "--muted")}}
      >
        <div>
          <h3 class="keke-category__heading">
            {{dCategoryLink category allowUncategorized="true"}}
            <span class="keke-category__topics">{{i18n
                (themePrefix "topics")
                count=category.totalTopicCount
              }}</span>
          </h3>
          {{#if category.description_excerpt}}
            <p class="keke-category__description">
              {{trustHTML category.description_excerpt}}
            </p>
          {{/if}}
        </div>

        {{#let (get category.featuredTopics "0") as |topic|}}
          {{#if topic}}
            <div class="keke-category__latest">
              <a class="keke-category__title" href={{topic.lastUnreadUrl}}>
                {{~trustHTML topic.fancyTitle~}}
              </a>
              <LatestPosts
                @topic={{topic}}
                @unreadPosts={{topic.unread_posts}}
                @unseen={{topic.unseen}}
              />
            </div>
          {{/if}}
        {{/let}}
      </li>
    {{/each}}
  </ul>
</template>;

export default CategoryList;
