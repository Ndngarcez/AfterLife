import { Component } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { MemoryExplorer } from './memory-explorer';

@Component({
  imports: [RouterOutlet, MemoryExplorer],
  selector: 'app-root',
  styleUrl: './app.css',
  templateUrl: './app.html',
})
export class App {}
