import React from 'react';
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import StatusBadge from '../components/StatusBadge';
import LoginPage from '../pages/LoginPage';
import { AuthProvider } from '../context/AuthContext';

describe('Admin Dashboard UI Components', () => {
  test('renders StatusBadge with correct status text', () => {
    render(<StatusBadge value="READY FOR PICKUP" />);
    expect(screen.getByText('READY FOR PICKUP')).toBeInTheDocument();
  });

  test('renders ELIOR PLATOS Admin LoginPage with demo quick access buttons', () => {
    render(
      <AuthProvider>
        <MemoryRouter>
          <LoginPage />
        </MemoryRouter>
      </AuthProvider>
    );
    expect(screen.getByText('ELIOR PLATOS')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /Sign In to Admin Dashboard/i })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /Demo Admin/i })).toBeInTheDocument();
  });
});
