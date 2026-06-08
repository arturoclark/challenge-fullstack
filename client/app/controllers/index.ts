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

interface CalendarDay {
  date: number;
  fullDate: string;
  dayName: string;
  events: Event[];
}

export default class IndexController extends Controller {
  @service declare apolloService: ApolloService;

  // Tracked so re-seeding from the server after a mutation re-renders the calendar.
  @tracked model: Event[] = [];

  @tracked currentDate = new Date();

  // The event whose detail/booking modal is open.
  @tracked selectedEvent: Event | null = null;

  get currentMonth(): string {
    return this.currentDate.toLocaleDateString('en-US', {
      month: 'long',
    });
  }

  get weekRange(): string {
    const weekStart = this.getWeekStart(this.currentDate);
    const weekEnd = new Date(weekStart);
    weekEnd.setDate(weekEnd.getDate() + 6);

    const startStr = weekStart.toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
    });
    const endStr = weekEnd.toLocaleDateString('en-US', {
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    });

    return `${startStr} - ${endStr}`;
  }

  get calendarDays(): CalendarDay[] {
    if (!this.model || this.model.length === 0) {
      return this.generateEmptyWeek();
    }

    const weekStart = this.getWeekStart(this.currentDate);
    const dayNames = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    const days: CalendarDay[] = [];

    for (let i = 0; i < 7; i++) {
      const date = new Date(weekStart);
      date.setDate(date.getDate() + i);

      const dateStr = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;

      const dayEvents = this.model.filter((event) => {
        try {
          let eventDate = event.start;
          if (eventDate.includes('T')) {
            eventDate = eventDate.split('T')[0];
          } else if (eventDate.includes(' ')) {
            eventDate = eventDate.split(' ')[0];
          }
          return eventDate === dateStr;
        } catch {
          return false;
        }
      });

      days.push({
        date: date.getDate(),
        fullDate: dateStr,
        dayName: dayNames[date.getDay()],
        events: dayEvents,
      });
    }

    return days;
  }

  private getWeekStart(date: Date): Date {
    const d = new Date(date);
    const day = d.getDay();
    const diff = d.getDate() - day;
    return new Date(d.setDate(diff));
  }

  private generateEmptyWeek(): CalendarDay[] {
    const weekStart = this.getWeekStart(this.currentDate);
    const dayNames = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    const days: CalendarDay[] = [];

    for (let i = 0; i < 7; i++) {
      const date = new Date(weekStart);
      date.setDate(date.getDate() + i);

      days.push({
        date: date.getDate(),
        fullDate: `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`,
        dayName: dayNames[date.getDay()],
        events: [],
      });
    }

    return days;
  }

  @action
  previousWeek(): void {
    this.currentDate = new Date(
      this.currentDate.setDate(this.currentDate.getDate() - 7),
    );
  }

  @action
  nextWeek(): void {
    this.currentDate = new Date(
      this.currentDate.setDate(this.currentDate.getDate() + 7),
    );
  }

  @action
  formatTimeOnly(dateString: string): string {
    const date = new Date(dateString);
    return date.toLocaleTimeString('en-US', {
      hour: '2-digit',
      minute: '2-digit',
    });
  }

  @action
  selectEvent(event: Event): void {
    this.selectedEvent = event;
  }

  @action
  stopPropagation(evt: { stopPropagation: () => void }): void {
    evt.stopPropagation();
  }

  @action
  closeModal(): void {
    this.selectedEvent = null;
  }

  // Re-fetch events from the server and re-point the open modal at the fresh
  // event so newly persisted bookings are reflected (network-only, see service).
  @action
  async refreshEvents(): Promise<void> {
    const response = await this.apolloService.fetchAllEvents();
    const events = Array.isArray(response)
      ? response
      : ((response as { events?: Event[] })?.events ?? []);
    this.model = events;

    if (this.selectedEvent) {
      const fresh = events.find((e) => e.id === this.selectedEvent?.id);
      if (fresh) {
        this.selectedEvent = fresh;
      }
    }
  }
}
