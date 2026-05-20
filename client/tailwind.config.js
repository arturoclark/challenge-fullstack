/* eslint-disable no-undef */
const path = require('path');

/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    path.resolve(__dirname, 'app/**/*.hbs'),
    path.resolve(__dirname, 'app/**/*.html'),
    path.resolve(__dirname, 'app/**/*.ts'),
  ],
  safelist: [{ pattern: /.*/ }],
  theme: {
    extend: {},
  },
  plugins: [],
};
