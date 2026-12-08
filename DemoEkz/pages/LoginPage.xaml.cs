using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using DemoEkz.Helpers;
using DemoEkz;

namespace DemoEkz
{
    public partial class LoginPage : Page
    {
        MessageHelper messageHelper = new MessageHelper();

        public LoginPage()
        {
            InitializeComponent();
        }

        private void LoginButton_Click(object sender, RoutedEventArgs e)
        {
            if (string.IsNullOrWhiteSpace(LoginBox.Text) ||
                string.IsNullOrWhiteSpace(PasswordInput.Password))
            {
                messageHelper.ShowWarning("введите логин и пароль");
                return;
            }

            try
            {
                string login = LoginBox.Text.Trim();
                string password = PasswordInput.Password;
                var user = Core.Context.Users.FirstOrDefault(u => u.Login == login);

                if (user == null || user.Password != password)
                {
                    messageHelper.ShowError("неверный логин или пароль");
                    return;
                }

                Core.CurrentUser = user;
                NavigationService.Navigate(new ProductsPage());
            }
            catch (Exception ex)
            {
                messageHelper.ShowError(ex.GetBaseException().Message);
            }
        }

        private void GuestButton_Click(object sender, RoutedEventArgs e)
        {
            Core.CurrentUser = null;
            NavigationService.Navigate(new ProductsPage());
        }
    }
}