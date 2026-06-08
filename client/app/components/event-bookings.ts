import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { action } from '@ember/object';
import { service } from '@ember/service';
import ApolloService, {
  BookingCancelledError,
  type Booking,
} from '../services/apollo-service';

interface EventArg {
  id: string;
  title: string;
  start: string;
  duration: number;
  bookings?: Booking[];
}

export interface EventBookingsSignature {
  Args: {
    event: EventArg;
    // Called after a booking is created so the parent can re-fetch fresh data.
    onChanged?: () => void | Promise<void>;
  };
}

interface Feedback {
  type: 'success' | 'error';
  message: string;
}

/**
 * Renders an event's read-only details, its list of bookings, and a
 * "New Booking" form. Shared between the calendar modal and the event
 * detail page so both surfaces behave identically.
 */
export default class EventBookingsComponent extends Component<EventBookingsSignature> {
  @service declare apolloService: ApolloService;

  @tracked showForm = false;
  @tracked feedback: Feedback | null = null;
  @tracked isSubmitting = false;

  @tracked firstName = '';
  @tracked lastName = '';
  @tracked notes = '';

  // Inline edit state. `editingId` is the id of the booking currently being
  // edited (null when none); the `edit*` fields back its pre-populated form.
  @tracked editingId: string | null = null;
  @tracked editFirstName = '';
  @tracked editLastName = '';
  @tracked editNotes = '';

  // The booking awaiting cancel-confirmation (null when the dialog is closed).
  // Drives the in-app confirmation modal instead of a native `window.confirm`.
  @tracked pendingCancel: Booking | null = null;

  // When an edit save targets a booking that another operator cancelled in the
  // meantime, this holds the cancellation timestamp and drives the
  // "restore this booking?" confirmation dialog. The in-progress edit stays open
  // (editingId / edit* fields) so confirming re-saves the same changes.
  @tracked pendingRevert: { cancelledAt: string | null } | null = null;

  // The booking list is always driven by the parent-provided event, so it
  // stays correct when the parent re-fetches after a create.
  get bookings(): Booking[] {
    return this.args.event.bookings ?? [];
  }

  get formattedDate(): string {
    return new Date(this.args.event.start).toLocaleDateString('en-US', {
      weekday: 'long',
      year: 'numeric',
      month: 'long',
      day: 'numeric',
    });
  }

  get formattedTime(): string {
    return new Date(this.args.event.start).toLocaleTimeString('en-US', {
      hour: '2-digit',
      minute: '2-digit',
    });
  }

  @action
  toggleForm(): void {
    this.showForm = !this.showForm;
    this.feedback = null;
  }

  // True when the given booking is the one currently being edited.
  isEditing = (id: string): boolean => this.editingId === id;

  // Formats a booking timestamp (inserted_at / updated_at) for display.
  // The backend returns naive datetimes, which `Date` reads as local time.
  formatTimestamp = (iso?: string | null): string => {
    if (!iso) return '';
    return new Date(iso).toLocaleString('en-US', {
      dateStyle: 'medium',
      timeStyle: 'short',
    });
  };

  // True when a booking has been modified since it was created, so the list can
  // surface an "edited" timestamp alongside the original "booked" time.
  wasEdited = (booking: Booking): boolean =>
    !!booking.updatedAt && booking.updatedAt !== booking.insertedAt;

  @action
  startEdit(booking: Booking): void {
    this.editingId = booking.id;
    this.editFirstName = booking.firstName;
    this.editLastName = booking.lastName;
    this.editNotes = booking.notes ?? '';
    this.feedback = null;
  }

  @action
  cancelEdit(): void {
    this.editingId = null;
  }

  @action
  updateEditField(
    field: 'editFirstName' | 'editLastName' | 'editNotes',
    evt: { target: { value: string } },
  ): void {
    this[field] = evt.target.value;
  }

  @action
  async submitEdit(evt: { preventDefault: () => void }): Promise<void> {
    evt.preventDefault();
    await this.saveEdit(false);
  }

  // Formats the pending booking's cancellation time for the revert dialog.
  get formattedCancelledAt(): string {
    const at = this.pendingRevert?.cancelledAt;
    if (!at) return 'an unknown time';
    return new Date(at).toLocaleString('en-US', {
      dateStyle: 'medium',
      timeStyle: 'short',
    });
  }

  // Dismisses the restore-confirmation dialog, leaving the edit form open.
  @action
  dismissRevert(): void {
    this.pendingRevert = null;
  }

  // Confirms the restore: re-saves the in-progress edit, reactivating the booking.
  @action
  async confirmRevert(): Promise<void> {
    if (this.isSubmitting) return;
    this.pendingRevert = null;
    await this.saveEdit(true);
  }

  // Persists the in-progress edit. When `revert` is true the backend reactivates
  // the booking if it was cancelled; when false, a cancelled booking surfaces a
  // `BookingCancelledError` that opens the restore-confirmation dialog instead.
  private async saveEdit(revert: boolean): Promise<void> {
    if (this.isSubmitting || this.editingId === null) return;

    const firstName = this.editFirstName.trim();
    const lastName = this.editLastName.trim();

    if (!firstName || !lastName) {
      this.feedback = {
        type: 'error',
        message: 'First name and last name are required.',
      };
      return;
    }

    this.isSubmitting = true;
    this.feedback = null;

    try {
      const booking = await this.apolloService.updateBooking({
        id: this.editingId,
        firstName,
        lastName,
        notes: this.editNotes.trim() || undefined,
        revertCancellation: revert,
      });

      this.feedback = {
        type: 'success',
        message: revert
          ? `Booking restored for ${booking.firstName} ${booking.lastName}.`
          : `Booking updated for ${booking.firstName} ${booking.lastName}.`,
      };
      this.editingId = null;
      // Let the parent re-fetch so the persisted changes show in the list.
      await this.args.onChanged?.();
    } catch (e: unknown) {
      if (e instanceof BookingCancelledError) {
        // Another operator cancelled this booking after we opened the edit form.
        // Ask whether to restore it rather than silently saving into a hidden row.
        this.pendingRevert = { cancelledAt: e.cancelledAt };
      } else {
        this.feedback = { type: 'error', message: this.extractErrorMessage(e) };
      }
    } finally {
      this.isSubmitting = false;
    }
  }

  // Opens the in-app confirmation dialog for the given booking.
  @action
  requestCancel(booking: Booking): void {
    if (this.isSubmitting) return;
    this.pendingCancel = booking;
  }

  // Dismisses the confirmation dialog without cancelling anything.
  @action
  dismissCancel(): void {
    this.pendingCancel = null;
  }

  // Keeps clicks inside the dialog panel from reaching the backdrop handler.
  @action
  stopPropagation(evt: { stopPropagation: () => void }): void {
    evt.stopPropagation();
  }

  @action
  async confirmCancel(): Promise<void> {
    const booking = this.pendingCancel;
    if (this.isSubmitting || booking === null) return;

    this.isSubmitting = true;
    this.feedback = null;

    try {
      await this.apolloService.cancelBooking(booking.id);

      // If we were editing the booking we just cancelled, drop the edit form.
      if (this.editingId === booking.id) this.editingId = null;

      this.feedback = {
        type: 'success',
        message: `Booking cancelled for ${booking.firstName} ${booking.lastName}.`,
      };
      this.pendingCancel = null;
      // Let the parent re-fetch so the cancelled booking drops out of the list.
      await this.args.onChanged?.();
    } catch (e: unknown) {
      this.pendingCancel = null;
      this.feedback = { type: 'error', message: this.extractErrorMessage(e) };
    } finally {
      this.isSubmitting = false;
    }
  }

  @action
  updateField(
    field: 'firstName' | 'lastName' | 'notes',
    evt: { target: { value: string } },
  ): void {
    this[field] = evt.target.value;
  }

  @action
  async submitBooking(evt: { preventDefault: () => void }): Promise<void> {
    evt.preventDefault();
    if (this.isSubmitting) return;

    const firstName = this.firstName.trim();
    const lastName = this.lastName.trim();

    if (!firstName || !lastName) {
      this.feedback = {
        type: 'error',
        message: 'First name and last name are required.',
      };
      return;
    }

    this.isSubmitting = true;
    this.feedback = null;

    try {
      const booking = await this.apolloService.createBooking({
        eventId: this.args.event.id,
        firstName,
        lastName,
        notes: this.notes.trim() || undefined,
      });

      this.feedback = {
        type: 'success',
        message: `Booking created for ${booking.firstName} ${booking.lastName}.`,
      };
      this.resetForm();
      this.showForm = false;
      // Let the parent re-fetch so the persisted booking shows in the list.
      await this.args.onChanged?.();
    } catch (e: unknown) {
      this.feedback = { type: 'error', message: this.extractErrorMessage(e) };
    } finally {
      this.isSubmitting = false;
    }
  }

  private resetForm(): void {
    this.firstName = '';
    this.lastName = '';
    this.notes = '';
  }

  private extractErrorMessage(e: unknown): string {
    const err = e as {
      errors?: { message: string }[];
      message?: string;
    };
    if (err?.errors?.length) {
      return err.errors.map((item) => item.message).join(', ');
    }
    return err?.message || 'Something went wrong saving the booking.';
  }
}
