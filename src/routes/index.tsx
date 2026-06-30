import { createBrowserRouter, Navigate } from 'react-router-dom'
import { AppLayout } from '@/layouts/AppLayout'

// Auth
import { Login } from '@/modules/auth/Login'
import { AcceptInvite } from '@/modules/auth/AcceptInvite'
// Dashboard
import { Dashboard } from '@/modules/dashboard/Dashboard'
// Properties
import { CreateProperty } from '@/modules/properties/CreateProperty'
import { PropertyDetail } from '@/modules/properties/detail/PropertyDetail'
import { TaskTracker } from '@/modules/properties/tasks/TaskTracker'
import { Journal } from '@/modules/properties/journal/Journal'
import { PropertySettings } from '@/modules/properties/settings/PropertySettings'
// Admin
import { UserManagement } from '@/modules/admin/users/UserManagement'
import { InviteUser } from '@/modules/admin/users/InviteUser'
import { Brands } from '@/modules/admin/brands/Brands'
import { Owners } from '@/modules/admin/owners/Owners'
import { Regions } from '@/modules/admin/regions/Regions'
// Logs
import { Logs } from '@/modules/logs/Logs'

// Routes per §8 (Module Inventory & Routes).
export const router = createBrowserRouter([
  { path: '/login', element: <Login /> },
  { path: '/invite/:token', element: <AcceptInvite /> },
  {
    path: '/',
    element: <AppLayout />,
    children: [
      { index: true, element: <Navigate to="/dashboard" replace /> },
      { path: 'dashboard', element: <Dashboard /> },
      { path: 'properties/new', element: <CreateProperty /> },
      { path: 'properties/:id', element: <PropertyDetail /> },
      { path: 'properties/:id/tasks', element: <TaskTracker /> },
      { path: 'properties/:id/journal', element: <Journal /> },
      { path: 'properties/:id/settings', element: <PropertySettings /> },
      { path: 'admin/users', element: <UserManagement /> },
      { path: 'admin/users/invite', element: <InviteUser /> },
      { path: 'admin/brands', element: <Brands /> },
      { path: 'admin/owners', element: <Owners /> },
      { path: 'admin/regions', element: <Regions /> },
      { path: 'logs', element: <Logs /> },
    ],
  },
])
