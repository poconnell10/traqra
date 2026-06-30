/**
 * ESLint — boundaries enforced at error level (Guardrail / Stack §2).
 *
 * Module boundary rule: code under src/modules/<m> must not import from another
 * module's internals. Cross-module sharing goes through src/shared/*.
 */
module.exports = {
  root: true,
  env: { browser: true, es2022: true },
  extends: [
    'eslint:recommended',
    'plugin:@typescript-eslint/recommended',
    'plugin:react-hooks/recommended',
  ],
  ignorePatterns: ['dist', '.eslintrc.cjs', 'supabase/functions/**'],
  parser: '@typescript-eslint/parser',
  parserOptions: {
    ecmaVersion: 'latest',
    sourceType: 'module',
  },
  plugins: ['react-refresh', '@typescript-eslint'],
  rules: {
    'react-refresh/only-export-components': ['warn', { allowConstantExport: true }],
    '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
    'no-restricted-imports': [
      'error',
      {
        patterns: [
          {
            group: ['@/modules/*/*'],
            message:
              'Do not import another module\'s internals. Share through src/shared/* instead (Stack §2 — boundaries enforced at error level).',
          },
        ],
      },
    ],
  },
  overrides: [
    {
      // The composition root wires modules into routes; it is allowed to import
      // each module's page entry point.
      files: ['src/routes/**/*', 'src/main.tsx'],
      rules: { 'no-restricted-imports': 'off' },
    },
  ],
}
