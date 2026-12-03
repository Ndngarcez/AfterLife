import { Component } from '@angular/core';
import { MemoryExplorer } from './memory-explorer';
import { ServerStatus } from './server-status';

@Component({
  imports: [MemoryExplorer, ServerStatus],
  selector: 'app-home',
  styleUrl: './home.css',
  templateUrl: './home.html',
})
export class Home {}

