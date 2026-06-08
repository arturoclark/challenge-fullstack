import Service from '@ember/service';
import { queryManager } from 'ember-apollo-client';
import query from 'peek-client/gql/queries/events.graphql';
import eventQuery from 'peek-client/gql/queries/event.graphql';
import createBookingMutation from 'peek-client/gql/mutations/create-booking.graphql';
import updateBookingMutation from 'peek-client/gql/mutations/update-booking.graphql';
import cancelBookingMutation from 'peek-client/gql/mutations/cancel-booking.graphql';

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

export interface Booking {
  id: string;
  firstName: string;
  lastName: string;
  notes: string | null;
  status?: string;
  cancelledAt?: string | null;
}

interface CreateBookingArgs {
  eventId: string;
  firstName: string;
  lastName: string;
  notes?: string;
}

interface UpdateBookingArgs {
  id: string;
  firstName: string;
  lastName: string;
  notes?: string;
}

interface ApolloClient {
  query(options: Record<string, unknown>, key?: string): Promise<unknown>;
  mutate(options: Record<string, unknown>, key?: string): Promise<unknown>;
}

export default class ApolloService extends Service {
  @queryManager
  declare apollo: ApolloClient;

  returnErrorStatus(e: ErrorResponse): ErrorStatus {
    const message = e.errors.map((item) => item.message).join(',');
    return { status: 'error', message };
  }

  async fetchAllEvents(): Promise<unknown> {
    return await this.apollo.query(
      { query, fetchPolicy: 'network-only' },
      'events',
    );
  }

  async fetchEvent(id: string): Promise<unknown> {
    return await this.apollo.query(
      { query: eventQuery, variables: { id }, fetchPolicy: 'network-only' },
      'event',
    );
  }

  async createBooking(args: CreateBookingArgs): Promise<Booking> {
    const booking = await this.apollo.mutate(
      {
        mutation: createBookingMutation,
        variables: {
          eventId: args.eventId,
          firstName: args.firstName,
          lastName: args.lastName,
          notes: args.notes ?? null,
        },
      },
      'createBooking',
    );

    return booking as Booking;
  }

  async updateBooking(args: UpdateBookingArgs): Promise<Booking> {
    const booking = await this.apollo.mutate(
      {
        mutation: updateBookingMutation,
        variables: {
          id: args.id,
          firstName: args.firstName,
          lastName: args.lastName,
          notes: args.notes ?? null,
        },
      },
      'updateBooking',
    );

    return booking as Booking;
  }

  async cancelBooking(id: string): Promise<Booking> {
    const booking = await this.apollo.mutate(
      {
        mutation: cancelBookingMutation,
        variables: { id },
      },
      'cancelBooking',
    );

    return booking as Booking;
  }
}

declare module '@ember/service' {
  interface Registry {
    'apollo-service': ApolloService;
  }
}
