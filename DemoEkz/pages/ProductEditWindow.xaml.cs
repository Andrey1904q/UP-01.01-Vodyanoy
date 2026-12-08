using System;
using System.Linq;
using System.Windows;
using DemoEkz.db;
using DemoEkz.Helpers;
using Microsoft.Win32;
using System.Data.Entity;
using System.Globalization;
using System.IO;

namespace DemoEkz
{
    public partial class ProductEditWindow : Window
    {
        private Products product;
        private string selectedPhoto;
        private MessageHelper message = new MessageHelper();

        public ProductEditWindow(Products currentProduct)
        {
            InitializeComponent();
            product = currentProduct;
            CategoryBox.ItemsSource = Core.Context.Categories.ToList();
            ManufacturerBox.ItemsSource = Core.Context.Manufacturers.ToList();
            SupplierBox.ItemsSource = Core.Context.Suppliers.ToList();
            UnitBox.ItemsSource = Core.Context.Units.ToList();
            if (product == null)
            {
                Title = "Добавление товара";
                IdPanel.Visibility = Visibility.Collapsed;
                PreviewImage.Source = PhotoHelper.Load(null);
                DiscountBox.Text = "0";
                StockBox.Text = "0";
            }
            else
            {
                Title = "Редактирование товара";
                DeleteButton.Visibility = Visibility.Visible;
                IdBox.Text = product.ProductID.ToString();
                ArticleBox.Text = product.Article;
                ArticleBox.IsReadOnly = true;
                NameBox.Text = product.ProductName;
                DescriptionBox.Text = product.Description;
                CategoryBox.SelectedValue = product.CategoryID;
                ManufacturerBox.SelectedValue = product.ManufacturerID;
                SupplierBox.SelectedValue = product.SupplierID;
                UnitBox.SelectedValue = product.UnitID;
                PriceBox.Text = product.Price.ToString();
                StockBox.Text = product.StockQuantity.ToString();
                DiscountBox.Text = product.Discount.ToString();
                PreviewImage.Source = PhotoHelper.Load(product.Photo);
            }
            TitleText.Text = Title;
        }

        private void DeleteButton_Click(object sender, RoutedEventArgs e)
        {
            if (Core.CurrentUser == null || Core.CurrentUser.RoleID != 1) return;
            if (product == null) return;
            try
            {
                if (Core.Context.OrderItems.Any(o => o.Article == product.Article))
                {
                    message.ShowWarning("Товар присутствует в заказе. Удалять его нельзя.");
                    return;
                }
                if (MessageBox.Show("Удалить товар «" + product.ProductName + "»? Отменить удаление нельзя.",
                    "Подтверждение удаления", MessageBoxButton.YesNo, MessageBoxImage.Warning) != MessageBoxResult.Yes) return;
                Core.Context.Products.Remove(product);
                try { Core.Context.SaveChanges(); }
                catch
                {
                    Core.Context.Entry(product).State = System.Data.Entity.EntityState.Unchanged;
                    throw;
                }
                message.ShowInfo("Товар удалён.");
                DialogResult = true;
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось удалить товар. Проверьте наличие связанных заказов.\n" + ex.GetBaseException().Message);
            }
        }

        private void ChoosePhoto_Click(object sender, RoutedEventArgs e)
        {
            OpenFileDialog dialog = new OpenFileDialog();
            dialog.Filter = "Изображения|*.jpg;*.jpeg;*.png;*.bmp";
            if (dialog.ShowDialog() != true) return;
            try
            {
                PreviewImage.Source = PhotoHelper.ReadImage(dialog.FileName);
                selectedPhoto = dialog.FileName;
            }
            catch (Exception)
            {
                message.ShowError("Не удалось открыть изображение. Выберите исправный файл JPG, PNG или BMP.");
            }
        }

        private bool ReadDecimal(string text, out decimal value)
        {
            return decimal.TryParse(text.Trim().Replace(',', '.'), NumberStyles.AllowDecimalPoint | NumberStyles.AllowLeadingSign,
                CultureInfo.InvariantCulture, out value);
        }

        private void SaveButton_Click(object sender, RoutedEventArgs e)
        {
            if (Core.CurrentUser == null || Core.CurrentUser.RoleID != 1)
            {
                message.ShowWarning("Сохранять товары может только администратор.");
                return;
            }
            if (string.IsNullOrWhiteSpace(ArticleBox.Text) || string.IsNullOrWhiteSpace(NameBox.Text) ||
                string.IsNullOrWhiteSpace(DescriptionBox.Text) || CategoryBox.SelectedValue == null ||
                ManufacturerBox.SelectedValue == null || SupplierBox.SelectedValue == null || UnitBox.SelectedValue == null)
            {
                message.ShowWarning("Заполните артикул, название, описание и выберите все значения из списков.");
                return;
            }
            decimal price, discount;
            int stock;
            if (!ReadDecimal(PriceBox.Text, out price) || price < 0 || price > 9999999999.99m || decimal.Round(price, 2) != price)
            {
                message.ShowWarning("Введите неотрицательную цену, не более двух знаков после запятой.");
                return;
            }
            if (!int.TryParse(StockBox.Text, out stock) || stock < 0)
            {
                message.ShowWarning("Количество должно быть целым неотрицательным числом.");
                return;
            }
            if (!ReadDecimal(DiscountBox.Text, out discount) || discount < 0 || discount > 100 || decimal.Round(discount, 2) != discount)
            {
                message.ShowWarning("Скидка должна быть от 0 до 100, не более двух знаков после запятой.");
                return;
            }

            bool isNew = product == null;
            Products item = product ?? new Products();
            string oldPhoto = item.Photo;
            string newPhoto = null;
            try
            {
                if (isNew)
                {
                    string article = ArticleBox.Text.Trim();
                    if (Core.Context.Products.Any(p => p.Article == article))
                    {
                        message.ShowWarning("Такой артикул уже существует. Введите другой.");
                        return;
                    }
                    item.Article = article;
                }
                if (selectedPhoto != null)
                {
                    newPhoto = PhotoHelper.Save(selectedPhoto);
                    item.Photo = newPhoto;
                }
                item.ProductName = NameBox.Text.Trim();
                item.Description = DescriptionBox.Text.Trim();
                item.CategoryID = (int)CategoryBox.SelectedValue;
                item.ManufacturerID = (int)ManufacturerBox.SelectedValue;
                item.SupplierID = (int)SupplierBox.SelectedValue;
                item.UnitID = (int)UnitBox.SelectedValue;
                item.Price = price;
                item.StockQuantity = stock;
                item.Discount = discount;
                if (isNew) Core.Context.Products.Add(item);
                Core.Context.SaveChanges();
            }
            catch (Exception ex)
            {
                // При ошибке отменяем несохранённые изменения и удаляем только новое фото.
                if (isNew)
                {
                    if (Core.Context.Entry(item).State == EntityState.Added)
                        Core.Context.Entry(item).State = EntityState.Detached;
                }
                else
                {
                    var entry = Core.Context.Entry(item);
                    entry.CurrentValues.SetValues(entry.OriginalValues);
                    entry.State = EntityState.Unchanged;
                }
                try { if (newPhoto != null) PhotoHelper.Delete(newPhoto); } catch { }
                message.ShowError("Не удалось сохранить товар. Проверьте данные и подключение к БД.\n" + ex.GetBaseException().Message);
                return;
            }
            if (newPhoto != null && !string.IsNullOrWhiteSpace(oldPhoto))
            {
                try
                {
                    string oldName = Path.GetFileName(oldPhoto);
                    bool used = Core.Context.Products.ToList().Any(p => p.Photo != null &&
                        string.Equals(Path.GetFileName(p.Photo), oldName, StringComparison.OrdinalIgnoreCase));
                    if (!used) PhotoHelper.Delete(oldPhoto);
                }
                catch (Exception ex)
                {
                    message.ShowWarning("Товар сохранён, но старое фото удалить не удалось.\n" + ex.Message);
                }
            }
            message.ShowInfo("Товар сохранён.");
            DialogResult = true;
        }
    }
}
