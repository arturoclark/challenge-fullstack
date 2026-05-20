import Service from '@ember/service';
import { queryManager } from 'ember-apollo-client';
import query from 'peek-client/gql/queries/events.graphql';

interface ErrorItem {
  message: string;
}

interface ErrorResponse {
  errors: ErrorItem[];
}

interface ErrorStatus {
  status: 'error';
  message: string;
}

interface ApolloClient {
  query(options: Record<string, unknown>, key?: string): Promise<unknown>;
}

export default class ApolloService extends Service {
  @queryManager
  declare apollo: ApolloClient;

  returnErrorStatus(e: ErrorResponse): ErrorStatus {
    const message = e.errors.map((item) => item.message).join(',');
    return { status: 'error', message };
  }

  async fetchAllEvents(): Promise<unknown> {
    return await this.apollo.query({ query }, 'events');
  }
}

declare module '@ember/service' {
  interface Registry {
    'apollo-service': ApolloService;
  }
}
