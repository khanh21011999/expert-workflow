// Anti-slop and complexity rules for ESLint (flat config).
// Use: copy to your repo, then in eslint.config.mjs:
//   import antiSlop from "./eslint.anti-slop.mjs";
//   export default [...yourExistingConfig, ...antiSlop];
// Install the optional plugins you uncomment below as devDependencies.

// import tseslint from "typescript-eslint";                                  // npm i -D typescript-eslint
// import comments from "@eslint-community/eslint-plugin-eslint-comments";    // npm i -D @eslint-community/eslint-plugin-eslint-comments
// import vitest from "@vitest/eslint-plugin";                                // npm i -D @vitest/eslint-plugin
// import jest from "eslint-plugin-jest";                                     // npm i -D eslint-plugin-jest

export default [
  {
    linterOptions: { reportUnusedDisableDirectives: "error" },
    rules: {
      // Leftovers (S5.6, S30.1)
      "no-console": "error",
      "no-debugger": "error",
      "no-warning-comments": ["error", { terms: ["todo", "fixme", "xxx", "hack"], location: "start" }],
      "no-unused-vars": "error",
      "no-unreachable": "error",

      // Size and complexity (S5.2, S5.3, S8)
      complexity: ["error", 10],
      "max-depth": ["error", 3],
      "max-params": ["error", 4],
      "max-lines-per-function": ["error", { max: 50, skipBlankLines: true, skipComments: true }],
      "max-lines": ["error", { max: 400, skipBlankLines: true, skipComments: true }],
      "max-nested-callbacks": ["error", 3],

      // Readability (S5, S6)
      "no-magic-numbers": ["warn", { ignore: [-1, 0, 1, 2], ignoreArrayIndexes: true, ignoreDefaultValues: true }],
      "no-else-return": "error",
      "no-nested-ternary": "error",
      eqeqeq: "error",
      "prefer-const": "error",
    },
  },

  // TypeScript: no escape hatches (S10.1)
  // ...tseslint.configs.recommended,
  // {
  //   rules: {
  //     "@typescript-eslint/no-explicit-any": "error",
  //     "@typescript-eslint/ban-ts-comment": ["error", { "ts-expect-error": "allow-with-description", "ts-ignore": true, "ts-nocheck": true }],
  //     "@typescript-eslint/no-non-null-assertion": "error",
  //   },
  // },

  // Every eslint-disable must be targeted and explained
  // {
  //   plugins: { "@eslint-community/eslint-comments": comments },
  //   rules: {
  //     "@eslint-community/eslint-comments/no-unlimited-disable": "error",
  //     "@eslint-community/eslint-comments/require-description": "error",
  //   },
  // },

  // Tests: no skipped or focused tests (S13.9), relaxed size limits
  // {
  //   files: ["**/*.test.*", "**/*.spec.*"],
  //   plugins: { vitest },            // or: plugins: { jest }
  //   rules: {
  //     "vitest/no-disabled-tests": "error",   // jest: "jest/no-disabled-tests"
  //     "vitest/no-focused-tests": "error",    // jest: "jest/no-focused-tests"
  //     "max-lines-per-function": "off",
  //     "no-magic-numbers": "off",
  //   },
  // },
];
