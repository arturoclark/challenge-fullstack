declare module 'ember-apollo-client' {
  import Service from '@ember/service';
  import { DocumentNode, ApolloQueryResult } from 'graphql';

  interface QueryOptions {
    query: DocumentNode;
    variables?: Record<string, any>;
  }

  export function queryManager(target: any, propertyKey: string): void;

  export class ApolloClient extends Service {
    query<T = any>(
      options: QueryOptions,
      resultKey?: string,
    ): Promise<T | ApolloQueryResult<T>>;
    watchQuery<T = any>(options: QueryOptions): any;
    mutate<T = any>(options: any): Promise<T | ApolloQueryResult<T>>;
  }
}
