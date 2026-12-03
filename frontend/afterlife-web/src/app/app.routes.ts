import { Routes } from '@angular/router';

export const routes: Routes = [
  { path: '', pathMatch: 'full', title: 'AfterLife — Histórias para as próximas gerações', loadComponent: () => import('./home').then(m => m.Home) },
  { path: 'memorias/:id', title: 'Memória de demonstração — AfterLife', loadComponent: () => import('./memory-page').then(m => m.MemoryPage) },
  { path: '**', title: 'Página não encontrada — AfterLife', loadComponent: () => import('./not-found').then(m => m.NotFound) },
];
