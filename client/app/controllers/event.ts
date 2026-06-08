import Controller from '@ember/controller';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import ApolloService, { type Booking } from '../services/apollo-service';

interface Event {
  id: string;
  title: string;
  start: string;
  duration: number;
  bookings?: Booking[];
}

export default class EventController extends Controller {
  @service declare apolloService: ApolloService;

  @tracked declare model: Event | null;

  // Re-fetch the event so a newly created booking shows in the list.
  @action
  async refreshEvent(): Promise<void> {
    if (!this.model) return;
    const response = await this.apolloService.fetchEvent(this.model.id);
    const event =
      response && typeof response === 'object' && 'event' in response
        ? (response as { event: Event | null }).event
        : (response as Event | null);
    if (event) {
      this.model = event;
    }
  }
}
