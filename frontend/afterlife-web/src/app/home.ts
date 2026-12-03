import { Component } from '@angular/core';
import { MemoryExplorer } from './memory-explorer';
import { ServerStatus } from './server-status';
import { RouterLink } from '@angular/router';

@Component({
  imports: [MemoryExplorer, ServerStatus, RouterLink],
  selector: 'app-home',
  styleUrl: './home.css',
  templateUrl: './home.html',
})
export class Home {}

