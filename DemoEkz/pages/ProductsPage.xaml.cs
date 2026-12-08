using System;
using System.Linq;
using DemoEkz.db;
using DemoEkz.Helpers;
using System.Windows.Input;
using System.Windows;
using System.Windows.Controls;

namespace DemoEkz
{
    public partial class ProductsPage : Page
    {
        private bool isReady;
        private bool editOpen;
        private MessageHelper message = new MessageHelper();

        private bool IsAdmin()
        {
            return Core.CurrentUser != null && Core.CurrentUser.RoleID == 1;
        }

        public ProductsPage()
        {
            InitializeComponent();
            DataContext = this;

            if (Core.CurrentUser == null)
            {
                UserNameText.Text = "Гость";
            }
            else
            {
                UserNameText.Text = Core.CurrentUser.FullName;

                if (Core.CurrentUser.RoleID == 1)
                {
                    RoleText.Text = "Администратор";
                    ManagerPanel.Visibility = Visibility.Visible;
                    AdminPanel.Visibility = Visibility.Visible;
                }
                if (Core.CurrentUser.RoleID == 2)
                {
                    RoleText.Text = "Менеджер";
                    ManagerPanel.Visibility = Visibility.Visible;
                }
                if (Core.CurrentUser.RoleID == 3)
                {
                    RoleText.Text = "Клиент";
                }
            }

            try
            {
                if (ManagerPanel.Visibility == Visibility.Visible)
                {
                    FilterBox.Items.Add("Все поставщики");
                    foreach (var supplier in Core.Context.Suppliers.ToList())
                    {
                        FilterBox.Items.Add(supplier.SupplierName);
                    }
                    FilterBox.SelectedIndex = 0;
                    SortBox.SelectedIndex = 0;
                }
                isReady = true;
                UpdateProducts();
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось загрузить товары. Проверьте подключение к БД.\n" + ex.GetBaseException().Message);
            }
        }

        private void UpdateProducts()
        {
            if (!isReady)
                return;

            try
            {
                var products = Core.Context.Products.ToList();

                if (Core.CurrentUser != null &&
                    (Core.CurrentUser.RoleID == 1 || Core.CurrentUser.RoleID == 2))
                {
                    string search = SearchBox.Text.Trim().ToLower();

                    if (search != "")
                    {
                        string[] words = search.Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
                        products = products.Where(p => words.All(word =>
                            string.Join(" ", p.ProductName, p.Article, p.Description,
                                p.Categories.CategoryName, p.Manufacturers.ManufacturerName,
                                p.Suppliers.SupplierName, p.Units.UnitName, p.Photo)
                            .ToLower().Contains(word))).ToList();
                    }

                    if (FilterBox.SelectedIndex > 0)
                    {
                        string supplier = FilterBox.SelectedItem.ToString();
                        products = products.Where(p => p.Suppliers.SupplierName == supplier).ToList();
                    }

                    if (SortBox.SelectedIndex == 1)
                    {
                        products = products.OrderBy(p => p.StockQuantity).ToList();
                    }
                    if (SortBox.SelectedIndex == 2)
                    {
                        products = products.OrderByDescending(p => p.StockQuantity).ToList();
                    }
                }

                ProductsList.ItemsSource = products;
                ProductsList.Items.Refresh();
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось загрузить товары. Проверьте подключение к БД.\n" + ex.GetBaseException().Message);
            }
        }

        private void SearchBox_TextChanged(object sender, TextChangedEventArgs e)
        {
            UpdateProducts();
        }

        private void SortBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            UpdateProducts();
        }

        private void FilterBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
        {
            UpdateProducts();
        }

        private void AddButton_Click(object sender, RoutedEventArgs e)
        {
            OpenEditor(null);
        }

        private void ProductCard_Click(object sender, MouseButtonEventArgs e)
        {
            if (!IsAdmin()) return;
            Products product = ((FrameworkElement)sender).DataContext as Products;
            if (product != null) OpenEditor(product);
        }

        private void OpenEditor(Products product)
        {
            if (!IsAdmin() || editOpen) return;
            editOpen = true;
            try
            {
                ProductEditWindow window = new ProductEditWindow(product);
                window.Owner = Window.GetWindow(this);
                if (window.ShowDialog() == true) UpdateProducts();
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось открыть форму товара.\n" + ex.GetBaseException().Message);
            }
            finally { editOpen = false; }
        }

        private void OrdersButton_Click(object sender, RoutedEventArgs e)
        {
            if (Core.CurrentUser == null || (Core.CurrentUser.RoleID != 1 && Core.CurrentUser.RoleID != 2)) return;
            NavigationService.Navigate(new OrdersPage());
        }

        private void ExitButton_Click(object sender, RoutedEventArgs e)
        {
            Core.CurrentUser = null;
            NavigationService.Navigate(new LoginPage());
            while (NavigationService.RemoveBackEntry() != null)
            {
            }
        }
    }

}
