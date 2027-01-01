import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import DMenu from "discourse/float-kit/components/d-menu";
import { reload } from "discourse/helpers/page-reloader";
import { updateColorSchemeCookie } from "discourse/lib/color-scheme-picker";
import cookie from "discourse/lib/cookie";
import DButton from "discourse/ui-kit/d-button";
import DDropdownMenu from "discourse/ui-kit/d-dropdown-menu";
import { i18n } from "discourse-i18n";

// The button for choosing the colours, at the bottom of the menu. It works like
// the one in Discourse's Horizon theme: the choice is remembered in the browser.
//
// The list has the default palette and those that can be chosen by users. Each
// needs a dark version whose name ends with ", tumma".
export default class PaletteSelector extends Component {
  @service session;
  @service site;

  select = (palette) => {
    updateColorSchemeCookie(palette.id);
    updateColorSchemeCookie(palette.darkId, { dark: true });
    reload();
  };

  iconColor = ({ color }) =>
    trustHTML(`--d-button-default-icon-color: #${color}`);

  get palettes() {
    const byName = new Map(
      [
        this.site.default_light_color_scheme,
        this.site.default_dark_color_scheme,
        ...(this.site.user_color_schemes ?? []),
      ].map((palette) => [palette?.name, palette])
    );

    return [...byName.values()]
      .filter((palette) => byName.has(`${palette?.name}, tumma`))
      .map(({ id, name, colors }) => ({
        id,
        name,
        darkId: byName.get(`${name}, tumma`).id,
        isSelected: id === this.selectedId,
        color: colors.find((color) => color.name === "quaternary").hex,
      }));
  }

  get selectedId() {
    return (
      Number(cookie("color_scheme_id")) ||
      this.session.userColorSchemeId ||
      this.site.default_light_color_scheme?.id
    );
  }

  <template>
    <DMenu
      @icon="paintbrush"
      @identifier="keke-palettes"
      @title={{i18n (themePrefix "choose_palette")}}
      @triggerClass="btn-flat sidebar-footer-actions-button"
    >
      <:content>
        <DDropdownMenu as |dropdown|>
          {{#each this.palettes as |palette|}}
            <dropdown.item>
              <DButton
                aria-pressed={{if palette.isSelected "true" "false"}}
                style={{this.iconColor palette}}
                @action={{fn this.select palette}}
                @icon={{if palette.isSelected "circle-check" "circle"}}
                @translatedLabel={{palette.name}}
              />
            </dropdown.item>
          {{/each}}
        </DDropdownMenu>
      </:content>
    </DMenu>
  </template>
}
