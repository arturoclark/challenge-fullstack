import Route from '@ember/routing/route';
import { service } from '@ember/service';
import ApolloService from '../services/apollo-service';

interface Event {
  id: string;
  title: string;
  start: string;
  duration: number;
}

export default class IndexRoute extends Route {
  @service
  declare apolloService: ApolloService;

  async model(): Promise<Event[]> {
    const response = await this.apolloService.fetchAllEvents();
    const events = Array.isArray(response)
      ? response
      : (response as { events: Event[] })?.events || [];
    return events;
  }
}
