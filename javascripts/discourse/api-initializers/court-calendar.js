import { apiInitializer } from "discourse/lib/api";

// The days come from the theme's settings, written as "11.1.-31.1."
// (day.month.-day.month.). On all other days the forum uses its own colours.
const CALENDAR = {
  melbourne: settings.melbourne,
  paris: settings.paris,
  london: settings.london,
  "new-york": settings.new_york,
};

// "11.1.-31.1." becomes [111, 131]: numbers that can be compared
function parseDays(text) {
  return [...text.matchAll(/(\d+)\.\s*(\d+)/g)].map(
    ([, day, month]) => Number(month) * 100 + Number(day)
  );
}

export default apiInitializer(() => {
  const now = new Date();
  const today = (now.getMonth() + 1) * 100 + now.getDate();

  const court = Object.keys(CALENDAR).find((name) => {
    const [first, last] = parseDays(CALENDAR[name]);
    return first <= today && today <= last;
  });

  // The colours are in color_definitions.scss
  if (court) {
    document.documentElement.dataset.court = court;
  }
});
