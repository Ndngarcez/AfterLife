import { Component, signal } from '@angular/core';
import { RouterLink } from '@angular/router';

@Component({
  selector: 'app-last-message',
  imports: [RouterLink],
  templateUrl: './last-message.html',
  styleUrl: './last-message.css',
})
export class LastMessage {
  readonly revealed = signal(false);
}
