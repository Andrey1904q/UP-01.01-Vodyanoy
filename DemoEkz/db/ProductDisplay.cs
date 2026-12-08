using System.Windows;
using System.Windows.Media.Imaging;

namespace DemoEkz.db
{
    public partial class Products
    {
        public BitmapImage ImageP { get { return PhotoHelper.Load(Photo); } }
        public decimal FinalPrice { get { return Price - Price * Discount / 100; } }
        public string RowColor
        {
            get
            {
                if (StockQuantity == 0) return "LightBlue";
                if (Discount > 15) return "#2E8B57";
                return "White";
            }
        }
        public Visibility OldPriceVisibility
        {
            get { return Discount > 0 ? Visibility.Visible : Visibility.Collapsed; }
        }
    }
}
