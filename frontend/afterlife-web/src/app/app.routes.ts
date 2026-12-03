import { Routes } from '@angular/router';

export const routes: Routes = [
  { path: '', pathMatch: 'full', loadComponent: () => import('./home').then(m => m.Home) },
  { path: 'memorias/:id', loadComponent: () => import('./memory-page').then(m => m.MemoryPage) },
  { path: '**', redirectTo: '' },
];
