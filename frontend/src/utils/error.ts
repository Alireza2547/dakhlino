export function getErrorMessage(error: any): string {
  if (!error.response)
    return 'ارتباط با سرور برقرار نشد. اتصال اینترنت خود را بررسی کنید و دوباره تلاش کنید.'
  if (error.response.status === 401) return 'نشست شما منقضی شده است. دوباره وارد حساب کاربری شوید.'
  const errors = error.response.data?.errors
  if (error.response.status === 422 && errors) return Object.values(errors).flat().join('، ')
  return error.response.data?.message ?? 'عملیات انجام نشد. لطفاً دوباره تلاش کنید.'
}
