using System;
using System.Linq;
using System.Windows;
using System.Data.Entity;
using DemoEkz.db;
using DemoEkz.Helpers;

namespace DemoEkz
{
    public partial class OrderEditWindow : Window
    {
        private Orders order;
        private MessageHelper message = new MessageHelper();

        public OrderEditWindow(Orders currentOrder)
        {
            InitializeComponent();
            order = currentOrder;
            StatusBox.ItemsSource = Core.Context.OrderStatuses.ToList();
            PickupBox.ItemsSource = Core.Context.PickupPoints.ToList();
            UserBox.ItemsSource = Core.Context.Users.ToList();
            if (order == null)
            {
                Title = "Добавление заказа";
                IdBox.Text = "Присваивается автоматически";
                OrderDateBox.SelectedDate = DateTime.Today;
                DeliveryDateBox.SelectedDate = DateTime.Today;
            }
            else
            {
                Title = "Редактирование заказа";
                IdBox.Text = order.OrderID.ToString();
                StatusBox.SelectedValue = order.StatusID;
                PickupBox.SelectedValue = order.PickupPointID;
                UserBox.SelectedValue = order.UserID;
                OrderDateBox.SelectedDate = order.OrderDate;
                DeliveryDateBox.SelectedDate = order.DeliveryDate;
                CodeBox.Text = order.PickupCode.ToString();
                DeleteButton.Visibility = Visibility.Visible;
            }
            TitleText.Text = Title;
        }

        private bool IsAdmin()
        {
            return Core.CurrentUser != null && Core.CurrentUser.RoleID == 1;
        }

        private void SaveButton_Click(object sender, RoutedEventArgs e)
        {
            if (!IsAdmin()) return;
            if (StatusBox.SelectedValue == null || PickupBox.SelectedValue == null ||
                UserBox.SelectedValue == null || !OrderDateBox.SelectedDate.HasValue || !DeliveryDateBox.SelectedDate.HasValue)
            {
                message.ShowWarning("Выберите статус, пункт выдачи, пользователя и обе даты.");
                return;
            }
            if (DeliveryDateBox.SelectedDate.Value.Date < OrderDateBox.SelectedDate.Value.Date)
            {
                message.ShowWarning("Дата выдачи не может быть раньше даты заказа.");
                return;
            }
            int code;
            if (!int.TryParse(CodeBox.Text, out code) || code <= 0)
            {
                message.ShowWarning("Введите положительное целое число в поле кода выдачи.");
                return;
            }
            bool isNew = order == null;
            Orders item = order ?? new Orders();
            try
            {
                item.StatusID = (int)StatusBox.SelectedValue;
                item.PickupPointID = (int)PickupBox.SelectedValue;
                item.UserID = (int)UserBox.SelectedValue;
                item.OrderDate = OrderDateBox.SelectedDate.Value.Date;
                item.DeliveryDate = DeliveryDateBox.SelectedDate.Value.Date;
                item.PickupCode = code;
                if (isNew) Core.Context.Orders.Add(item);
                Core.Context.SaveChanges();
            }
            catch (Exception ex)
            {
                var entry = Core.Context.Entry(item);
                if (isNew) entry.State = EntityState.Detached;
                else
                {
                    entry.CurrentValues.SetValues(entry.OriginalValues);
                    entry.State = EntityState.Unchanged;
                }
                message.ShowError("Не удалось сохранить заказ. Проверьте данные и подключение к БД.\n" + ex.GetBaseException().Message);
                return;
            }
            message.ShowInfo("Заказ сохранён.");
            DialogResult = true;
        }

        private void DeleteButton_Click(object sender, RoutedEventArgs e)
        {
            if (!IsAdmin() || order == null) return;
            if (MessageBox.Show("Удалить заказ №" + order.OrderID + " и все его позиции? Отменить удаление нельзя.",
                "Подтверждение удаления", MessageBoxButton.YesNo, MessageBoxImage.Warning) != MessageBoxResult.Yes) return;
            try
            {
                // Позиции заказа удаляются вместе с заказом, иначе внешний ключ не позволит удалить заказ.
                // Отдельный контекст не оставляет несохранённых удалений в общем контексте при ошибке.
                using (var context = new Alsh_AndreyEntities1())
                {
                    var item = context.Orders.Find(order.OrderID);
                    if (item != null)
                    {
                        var positions = context.OrderItems.Where(o => o.OrderID == order.OrderID).ToList();
                        context.OrderItems.RemoveRange(positions);
                        context.Orders.Remove(item);
                        context.SaveChanges();
                    }
                }
                foreach (var position in Core.Context.OrderItems.Local.Where(o => o.OrderID == order.OrderID).ToList())
                    Core.Context.Entry(position).State = EntityState.Detached;
                Core.Context.Entry(order).State = EntityState.Detached;
                message.ShowInfo("Заказ удалён.");
                DialogResult = true;
            }
            catch (Exception ex)
            {
                message.ShowError("Не удалось удалить заказ. Проверьте подключение к БД.\n" + ex.GetBaseException().Message);
            }
        }
    }
}
