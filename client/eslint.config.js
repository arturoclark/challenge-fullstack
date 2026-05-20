import js from '@eslint/js';
import babelParser from '@babel/eslint-parser';
import tsParser from '@typescript-eslint/parser';
import tsPlugin from '@typescript-eslint/eslint-plugin';
import emberPlugin from 'eslint-plugin-ember';
import nodePlugin from 'eslint-plugin-n';
import qunitPlugin from 'eslint-plugin-qunit';
import prettierPlugin from 'eslint-plugin-prettier';

const nodeGlobals = {
  console: 'readonly',
  globalThis: 'readonly',
  process: 'readonly',
  Buffer: 'readonly',
  __dirname: 'readonly',
  __filename: 'readonly',
  module: 'writable',
  require: 'readonly',
};

export default [
  {
    ignores: [
      'blueprints/*/files/**',
      'dist/**',
      'coverage/**',
      '.*/**',
      '.node_modules.ember-try/**',
      'node_modules/**',
    ],
  },
  {
    files: ['**/*.js'],
    languageOptions: {
      parser: babelParser,
      parserOptions: {
        ecmaVersion: 'latest',
        sourceType: 'module',
        requireConfigFile: false,
        babelOptions: {
          plugins: [
            [
              '@babel/plugin-proposal-decorators',
              { decoratorsBeforeExport: true },
            ],
          ],
        },
      },
    },
    plugins: {
      ember: emberPlugin,
      prettier: prettierPlugin,
    },
    rules: {
      ...js.configs.recommended.rules,
      ...emberPlugin.configs.recommended.rules,
      ...prettierPlugin.configs.recommended.rules,
    },
  },
  {
    files: ['**/*.ts', '**/*.tsx'],
    languageOptions: {
      parser: tsParser,
      parserOptions: {
        ecmaVersion: 'latest',
        sourceType: 'module',
      },
    },
    plugins: {
      '@typescript-eslint': tsPlugin,
      ember: emberPlugin,
      prettier: prettierPlugin,
    },
    rules: {
      ...js.configs.recommended.rules,
      ...tsPlugin.configs.recommended.rules,
      ...emberPlugin.configs.recommended.rules,
      ...prettierPlugin.configs.recommended.rules,
    },
  },
  {
    files: [
      'ember-cli-build.js',
      '.prettierrc.js',
      '.stylelintrc.js',
      '.template-lintrc.js',
      'testem.js',
      'config/**/*.js',
      'blueprints/*/index.js',
      'lib/*/index.js',
      'server/**/*.js',
    ],
    languageOptions: {
      sourceType: 'script',
      ecmaVersion: 'latest',
      globals: nodeGlobals,
    },
    plugins: {
      n: nodePlugin,
    },
    rules: {
      ...js.configs.recommended.rules,
      ...nodePlugin.configs.recommended.rules,
    },
  },
  {
    files: ['tests/**/*-test.{js,ts}'],
    plugins: {
      qunit: qunitPlugin,
    },
    rules: {
      ...qunitPlugin.configs.recommended.rules,
    },
  },
  {
    files: ['**/*.d.ts'],
    rules: {
      '@typescript-eslint/no-explicit-any': 'off',
      '@typescript-eslint/no-unused-vars': 'off',
    },
  },
];
