import { t } from "@/i18n";

import packageJson from "../../package.json";

const currentYear = new Date().getFullYear();

// Product identity for the exe Vigil distribution. exe Vigil is an
// AGPL-3.0 fork of ARTEX (https://github.com/BaaRai/ARTEX) by Autumn-27,
// repackaged and maintained by exe Cybersecurity Solutions. The upstream
// engine identity lives elsewhere in the codebase and is intentionally
// unchanged; this is the single place the operator-facing brand is set.
export const APP_CONFIG = {
  name: "exe Vigil",
  version: packageJson.version,
  copyright: `© ${currentYear}, exe Cybersecurity Solutions. Based on ARTEX (AGPL-3.0).`,
  meta: {
    title: t("exe Vigil — Elite Autonomous Offensive Security Platform"),
    description: t("Console for the LLM-driven autonomous penetration testing platform"),
  },
};
