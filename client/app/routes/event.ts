import Route from '@ember/routing/route';
import { service } from '@ember/service';
import ApolloService, { type Booking } from '../services/apollo-service';

interface Event {
  id: string;
  title: string;
  start: string;
  duration: number;
  bookings?: Booking[];
}

export default class EventRoute extends Route {
  @service declare apolloService: ApolloService;

  async model(params: { event_id: string }): Promise<Event | null> {
    try {
      const response = await this.apolloService.fetchEvent(params.event_id);
      const event =
        response && typeof response === 'object' && 'event' in response
          ? (response as { event: Event | null }).event
          : (response as Event | null);
      return event ?? null;
    } catch {
      // Unknown id (or any fetch error) renders the "not found" state.
      return null;
    }
  }
}
