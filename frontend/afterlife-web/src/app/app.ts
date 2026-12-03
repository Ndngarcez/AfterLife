import { Component } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { MemoryExplorer } from './memory-explorer';
import { ServerStatus } from './server-status';

@Component({
  imports: [RouterOutlet, MemoryExplorer, ServerStatus],
  selector: 'app-root',
  styleUrl: './app.css',
  templateUrl: './app.html',
})
export class App {}
