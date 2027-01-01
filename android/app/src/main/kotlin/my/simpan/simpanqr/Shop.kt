package my.simpan.simpanqr

import android.app.Activity
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClient.BillingResponseCode
import com.android.billingclient.api.BillingClient.ProductType
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import io.flutter.plugin.common.MethodChannel

/** The one-time product in Play Console. Its id can never change once people own it. */
private const val PRODUCT = "premium"

/**
 * Sells Premium through the Google Play app, which does everything online. SimpanQR
 * itself has no internet permission. Replies are null when Google Play cannot answer.
 */
internal class Shop(private val app: Activity) {
    private var buying: MethodChannel.Result? = null
    private val client = BillingClient.newBuilder(app)
        .setListener { result, purchases -> ui { bought(result,purchases.orEmpty()) } }
        // Paying in cash at a shop finishes later.
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    fun close() = client.endConnection()

    /** Answers can come on any thread, but Flutter takes them on the main one. */
    private fun ui(run: () -> Unit) = app.runOnUiThread(run)
    private val BillingResult.ok get() = responseCode == BillingResponseCode.OK

    private val waiting = mutableListOf<(Boolean) -> Unit>()
    private fun connect(run: (Boolean) -> Unit) {
        if (client.isReady) return run(true)
        waiting += run
        if (waiting.size > 1) return
        fun answer(ok: Boolean) = ui {
            val all = waiting.toList()
            waiting.clear()
            all.forEach { it(ok) }
        }
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) = answer(result.ok)
            override fun onBillingServiceDisconnected() = answer(false)
        })
    }

    /** Whether Premium is owned: yes, pending or no. Google Play remembers this offline. */
    fun owned(reply: MethodChannel.Result) = connect { ok ->
        if (!ok) return@connect reply.success(null)
        val query = QueryPurchasesParams.newBuilder().setProductType(ProductType.INAPP).build()
        client.queryPurchasesAsync(query) { result, purchases ->
            ui { reply.success(if (result.ok) state(purchases) else null) }
        }
    }

    private fun state(purchases: List<Purchase>): String {
        val ours = purchases.filter { PRODUCT in it.products }
        val paid = ours.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }
        // Google refunds a purchase that is not acknowledged within three days. One that
        // fails here is tried again the next time the app opens.
        for (purchase in paid) if (!purchase.isAcknowledged) client.acknowledgePurchase(
            AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build()) {}
        return when {
            paid.isNotEmpty() -> "yes"
            ours.any { it.purchaseState == Purchase.PurchaseState.PENDING } -> "pending"
            else -> "no"
        }
    }

    private fun details(run: (ProductDetails?) -> Unit) = connect { ok ->
        if (!ok) return@connect run(null)
        val product = QueryProductDetailsParams.Product.newBuilder()
            .setProductId(PRODUCT).setProductType(ProductType.INAPP).build()
        client.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(listOf(product)).build()) {
            result, found -> ui { run(if (result.ok) found.productDetailsList.firstOrNull() else null) }
        }
    }

    /** The price in the buyer's own currency. */
    fun price(reply: MethodChannel.Result) =
        details { reply.success(it?.oneTimePurchaseOfferDetails?.formattedPrice) }

    /** Opens Google Play's payment sheet and replies once it closes. */
    fun buy(reply: MethodChannel.Result) {
        if (buying != null) return reply.success(null)
        buying = reply
        details { product ->
            if (product == null) return@details finish(null)
            val item = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product)
            product.oneTimePurchaseOfferDetails?.offerToken?.let { item.setOfferToken(it) }
            val result = client.launchBillingFlow(app,
                BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(item.build())).build())
            if (!result.ok) bought(result,emptyList())
        }
    }

    private fun bought(result: BillingResult, purchases: List<Purchase>) {
        when(result.responseCode) {
            BillingResponseCode.OK -> finish(state(purchases))
            BillingResponseCode.USER_CANCELED -> finish("cancelled")
            BillingResponseCode.ITEM_ALREADY_OWNED -> buying?.let { buying = null; owned(it) }
            else -> finish(null)
        }
    }

    private fun finish(answer: String?) {
        buying?.success(answer)
        buying = null
    }
}
