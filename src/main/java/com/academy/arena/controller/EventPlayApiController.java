package com.academy.arena.controller;

import com.academy.arena.service.EventBoardService;
import com.academy.arena.service.EventBoardService.DivineAwardDto;
import com.academy.arena.service.EventBoardService.DivineDto;
import com.academy.arena.service.EventBoardService.KingAwardDto;
import com.academy.arena.service.EventBoardService.KingDto;
import com.academy.arena.service.EventBoardService.LadderAwardDto;
import com.academy.arena.service.EventBoardService.LadderDto;
import com.academy.arena.service.EventBoardService.WishlistAwardDto;
import com.academy.arena.service.EventBoardService.WishlistDto;
import com.academy.arena.service.EventPlayService;
import com.academy.arena.service.EventPlayService.AwardTurntableDto;
import com.academy.arena.service.EventPlayService.CardsDto;
import com.academy.arena.service.EventPlayService.EggAwardDto;
import com.academy.arena.service.EventPlayService.EggDto;
import com.academy.arena.service.EventPlayService.FlipDto;
import com.academy.arena.service.EventPlayService.HeroChangeDto;
import com.academy.arena.service.EventPlayService.ShopDto;
import com.academy.arena.service.EventPlayService.SpinDto;
import com.academy.arena.service.EventPlayService.TurntableDto;
import com.academy.arena.service.EventPlayService.WishAwardDto;
import com.academy.arena.service.EventPlayService.WishDto;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Sự kiện quay thưởng: Xem Bói, Luân Hồi, Lật Thẻ, Lật Trứng, Cầu Nguyện, Đơn Ước Nguyện, Quẻ, Quà Mừng, Game Quốc Vương. */
@RestController
@RequestMapping("/api/original/events/play")
public class EventPlayApiController {

    private final EventPlayService service;

    private final EventBoardService boards;

    public EventPlayApiController(EventPlayService service, EventBoardService boards) {
        this.service = service;
        this.boards = boards;
    }

    @PostMapping("/buy")
    public ShopDto buy(@RequestParam int item, @RequestParam int count) { return service.buy(item, count); }

    @GetMapping("/turntable")
    public TurntableDto turntable() { return service.turntable(); }

    @PostMapping("/turntable/spin")
    public SpinDto spin(@RequestParam int count) { return service.spin(count); }

    @PostMapping("/turntable/box")
    public AwardTurntableDto turntableBox() { return service.turntableBox(); }

    @GetMapping("/hero-change")
    public HeroChangeDto heroChange() { return service.heroChange(); }

    @PostMapping("/hero-change")
    public HeroChangeDto changeHero(@RequestParam int target, @RequestParam long instanceId) { return service.changeHero(target, instanceId); }

    @GetMapping("/cards")
    public CardsDto cards() { return service.cards(); }

    @PostMapping("/cards/flip")
    public FlipDto flip(@RequestParam int pos) { return service.flip(pos); }

    @PostMapping("/cards/refresh")
    public CardsDto refreshCards() { return service.refreshCards(); }

    @GetMapping("/egg")
    public EggDto egg() { return service.egg(); }

    @PostMapping("/egg/choose")
    public EggDto chooseEgg(@RequestParam int index) { return service.chooseEgg(index); }

    @PostMapping("/egg/flip")
    public EggAwardDto flipEgg(@RequestParam int pos) { return service.flipEgg(pos); }

    @GetMapping("/wish")
    public WishDto wish() { return service.wish(); }

    @PostMapping("/wish/choose")
    public WishDto chooseWish(@RequestParam long heroId) { return service.chooseWish(heroId); }

    @PostMapping("/wish/pull")
    public WishAwardDto pullWish(@RequestParam int count) { return service.pullWish(count); }

    /** POST vì lần gọi đầu trong ngày ghi điểm đăng nhập. */
    @PostMapping("/wishlist")
    public WishlistDto wishlist() { return boards.wishlist(); }

    @PostMapping("/wishlist/pick")
    public WishlistDto pickWish(@RequestParam int slot, @RequestParam int choice) { return boards.pickWish(slot, choice); }

    @PostMapping("/wishlist/lock")
    public WishlistDto lockWishes() { return boards.lockWishes(); }

    @PostMapping("/wishlist/claim")
    public WishlistAwardDto claimWish(@RequestParam int slot) { return boards.claimWish(slot); }

    @PostMapping("/wishlist/buy")
    public WishlistDto buyWishPoints(@RequestParam int count) { return boards.buyWishPoints(count); }

    @GetMapping("/divine")
    public DivineDto divine() { return boards.divine(); }

    @PostMapping("/divine/draw")
    public DivineAwardDto divineDraw(@RequestParam int count) { return boards.divineDraw(count); }

    @PostMapping("/divine/refresh")
    public DivineDto divineRefresh() { return boards.divineRefresh(); }

    @GetMapping("/ladder")
    public LadderDto ladder() { return boards.ladder(); }

    @PostMapping("/ladder/draw")
    public LadderAwardDto ladderDraw() { return boards.ladderDraw(); }

    @GetMapping("/king")
    public KingDto king() { return boards.king(); }

    @PostMapping("/king/roll")
    public KingDto kingRoll() { return boards.kingRoll(); }

    @PostMapping("/king/claim")
    public KingAwardDto kingClaim() { return boards.kingClaim(); }
}
