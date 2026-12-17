import api from '@/services/api'

const authService = {
  async login(email: string, password: string) {
    const { data } = await api.post('auth/login', { email, password })
    localStorage.setItem('token', data.token)
    localStorage.setItem('user', JSON.stringify(data.user))
    return data
  },

  async register(name: string, email: string, password: string, passwordConfirmation: string) {
    const { data } = await api.post('auth/register', {
      name,
      email,
      password,
      password_confirmation: passwordConfirmation,
    })
    localStorage.setItem('token', data.token)
    localStorage.setItem('user', JSON.stringify(data.user))
    return data
  },

  async logout() {
    try {
      await api.post('auth/logout')
    } finally {
      localStorage.removeItem('token')
      localStorage.removeItem('user')
    }
  },
}

export default authService
