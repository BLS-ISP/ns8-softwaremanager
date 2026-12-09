const path = require("path");
const { defineConfig } = require("@vue/cli-service");

module.exports = defineConfig({
  publicPath: "./",
  productionSourceMap: false,
  css: {
    loaderOptions: {
      sass: {
        sassOptions: {
          quietDeps: true,
        },
      },
    },
  },
  configureWebpack: {
    resolve: {
      alias: {
        crypto: path.resolve(__dirname, "src/shims/crypto.js"),
      },
    },
  },
  chainWebpack: (config) => {
    config.performance.hints(false);
    // NS8 core (`cluster/modules.py` `_get_downloaded_logos`) discovers installed app icons via
    // `glob('/var/lib/nethserver/cluster/ui/apps/<instance>/img/*logo*png')`.
    // Disable Webpack 5 asset base64 inlining so `module_default_logo.png` is always emitted to `dist/img/`.
    config.module
      .rule("images")
      .set("parser", {
        dataUrlCondition: {
          maxSize: 0,
        },
      });
  },
});
