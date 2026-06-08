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

// A GraphQL error entry, including the custom keys Absinthe attaches to it.
interface GraphQLErrorItem {
  message?: string;
  code?: string;
  cancelled_at?: string | null;
  cancelledAt?: string | null;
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
  insertedAt?: string | null;
  updatedAt?: string | null;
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
  // When true, reactivate the booking if it was cancelled while applying changes.
  revertCancellation?: boolean;
}

/**
 * Thrown when an update targets a booking that has been cancelled (soft-deleted)
 * since the operator last loaded it. Carries the cancellation timestamp so the UI
 * can prompt the operator to confirm restoring it.
 */
export class BookingCancelledError extends Error {
  cancelledAt: string | null;

  constructor(cancelledAt: string | null) {
    super('This booking was cancelled and is no longer active.');
    this.name = 'BookingCancelledError';
    this.cancelledAt = cancelledAt;
  }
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
    try {
      const booking = await this.apollo.mutate(
        {
          mutation: updateBookingMutation,
          variables: {
            id: args.id,
            firstName: args.firstName,
            lastName: args.lastName,
            notes: args.notes ?? null,
            revertCancellation: args.revertCancellation ?? false,
          },
        },
        'updateBooking',
      );

      return booking as Booking;
    } catch (e: unknown) {
      const cancelled = this.findCancelledError(e);
      if (cancelled) {
        throw new BookingCancelledError(cancelled);
      }
      throw e;
    }
  }

  // Inspects a GraphQL error payload for the backend's BOOKING_CANCELLED signal,
  // returning the cancellation timestamp (or null) when present, else undefined.
  private findCancelledError(e: unknown): string | null | undefined {
    const err = e as {
      errors?: GraphQLErrorItem[];
      graphQLErrors?: GraphQLErrorItem[];
    };
    const items = err?.errors ?? err?.graphQLErrors ?? [];
    const match = items.find((item) => item?.code === 'BOOKING_CANCELLED');
    if (!match) return undefined;
    return match.cancelled_at ?? match.cancelledAt ?? null;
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
