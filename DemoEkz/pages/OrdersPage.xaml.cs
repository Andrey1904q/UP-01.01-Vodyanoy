using System;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Data.Entity;
using DemoEkz.db;
using DemoEkz.Helpers;

namespace DemoEkz
{
    public partial class OrdersPage : Page
    {
        private MessageHelper message = new MessageHelper();
        private bool editOpen;

        public OrdersPage()
        {
            InitializeComponent();
            if (Core.CurrentUser == null || (Core.CurrentUser.RoleID != 1 && Core.CurrentUser.RoleID != 2)) return;
            UserNameText.Text = Core.CurrentUser.FullName;
            if (IsAdmin()) AdminPanel.Visibility = Visibility.Visible;
            UpdateOrders();
        }

        private bool IsAdmin()
        {
            return Core.CurrentUser != null && Core.CurrentUser.RoleID == 1;
        }

        private void UpdateOrders()
        {
            try
            {
                OrdersList.ItemsSource = Core.Context.Orders.Include(o => o.OrderStatuses)
                    .Include(o => o.PickupPoints).ToList();
                OrdersList.Items.Refresh();
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось загрузить заказы. Проверьте подключение к БД.\n" + ex.GetBaseException().Message);
            }
        }

        private void AddButton_Click(object sender, RoutedEventArgs e)
        {
            OpenEditor(null);
        }

        private void OrderCard_Click(object sender, MouseButtonEventArgs e)
        {
            Orders order = ((FrameworkElement)sender).DataContext as Orders;
            if (order != null) OpenEditor(order);
        }

        private void OpenEditor(Orders order)
        {
            if (!IsAdmin() || editOpen) return;
            editOpen = true;
            try
            {
                OrderEditWindow window = new OrderEditWindow(order);
                window.Owner = Window.GetWindow(this);
                if (window.ShowDialog() == true) UpdateOrders();
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось открыть форму заказа.\n" + ex.GetBaseException().Message);
            }
            finally { editOpen = false; }
        }

        private void BackButton_Click(object sender, RoutedEventArgs e)
        {
            if (NavigationService.CanGoBack) NavigationService.GoBack();
            else NavigationService.Navigate(new ProductsPage());
        }
    }
}
