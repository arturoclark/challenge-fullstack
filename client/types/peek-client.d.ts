declare module 'peek-client/config/environment' {
  interface AppConfig {
    modulePrefix: string;
    environment: string;
    rootURL: string;
    locationType: string;
    EmberENV: {
      EXTEND_PROTOTYPES: boolean;
      FEATURES: Record<string, unknown>;
    };
    apollo: {
      apiURL: string;
    };
    APP: Record<string, unknown>;
  }
  const config: AppConfig;
  export default config;
}
